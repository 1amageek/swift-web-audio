import { SwiftRuntime } from './web.js'
import { WASI } from './index.js'
function check(value, label = 'assertion failed') {
  if (!value) throw Error(label)
}
function near(value, expected, tolerance = 0.0001) {
  check(
    Math.abs(value - expected) <= tolerance,
    value + ' expected ' + expected,
  )
}
const offline = () => new OfflineAudioContext(2, 4800, 48000)
export async function test() {
  const runtime = new SwiftRuntime()
  const wasi = new WASI(['Integration'], [], [], { debug: false })
  const module = await WebAssembly.compileStreaming(fetch('/integration.wasm'))
  console.log(
    [...new Set(WebAssembly.Module.imports(module).map((i) => i.module))].join(
      ',',
    ),
  )
  const instance = await WebAssembly.instantiate(module, {
    // No generated BridgeJS APIs are used. Reject any unexpected call from unused imports.
    bjs: Object.fromEntries(
      WebAssembly.Module.imports(module)
        .filter((i) => i.module === 'bjs')
        .map(({ name }) => [
          name,
          () => {
            throw Error('Unexpected BridgeJS call ' + name)
          },
        ]),
    ),
    javascript_kit: runtime.wasmImports,
    wasi_snapshot_preview1: wasi.wasiImport,
  })
  runtime.setInstance(instance)
  wasi.initialize(instance)
  instance.exports.exercise(-1)
  const run = (id, ...args) =>
    new Promise((resolve, reject) => {
      globalThis.testCall = { args, resolve, reject }
      try {
        instance.exports.exercise(id)
      } finally {
        delete globalThis.testCall
      }
    })
  const failures = []
  async function verify(name, fn) {
    try {
      await Promise.race([
        fn(),
        new Promise((_, reject) =>
          setTimeout(() => reject(Error('timeout')), 8000),
        ),
      ])

      console.log('PASS ' + name)
    } catch (e) {
      failures.push(name + ' ' + String(e) + ' ' + e.stack)
    }
  }
  await verify('sample timing and channel routing', async () => {
    const result = await run(0)
    check(result.getChannelData(0).every((v) => v === 0))
    const right = result.getChannelData(1)
    for (let i = 0; i < 4800; i++)
      near(
        right[i],
        i >= 3840 ? 0 : Math.max(0, Math.min(0.5, (i - 480) / 1920)),
      )
  })
  await verify('PCM offset, split, delay', async () => {
    const samples = (await run(1, offline())).getChannelData(0)
    for (let i = 0; i < samples.length; i++)
      near(samples[i], [0.125, -0.25, 0.75][i - 480] ?? 0, 0.0002)
  })
  await verify('periodic wave, stereo pan', async () => {
    const buffer = await run(2, offline())
    const left = buffer.getChannelData(0)
    for (let i = 0; i < 4800; i++)
      near(left[i], i < 2400 ? Math.sin((i * Math.PI) / 24) : 0, 0.002)
    check(buffer.getChannelData(1).every((v) => Math.abs(v) < 1e-5))
  })
  await verify('all biquads, IIR response, analyser', async () => {
    const { low, high, magnitude, phase, fft } = await run(3, offline())
    near(low, 1)
    near(high, 0, 0.001)
    near(magnitude, 0.5)
    near(phase, 0)
    check(fft)
  })
  await verify('wave shaping and convolution', async () =>
    near((await run(4, offline())).getChannelData(0)[1024], 0.5),
  )
  await verify('spatial audio and compressor', async () =>
    check(await run(5, offline())),
  )
  await verify('retain and release across calls', async () => {
    const ctx = offline()
    for (let i = 0; i < 64; i++) {
      const gain = await run(6, ctx)
      check((await run(7)) === gain && (await run(7)) === undefined)
      near(gain.gain.value, 0.375)
    }
  })
  await verify('automation curves', async () => {
    const a = (await run(8, offline())).getChannelData(0)
    near(a[480], 1, 0.003)
    near(a[1920], 0.5, 0.003)
    near(a[3360], Math.exp(-1), 0.003)
  })
  await verify('live lifecycle and media streams', async () => {
    const live = await run(9)
    try {
      await run(10, live)
      check((await run(17, live)) === 'running')
      check(await run(13, live, new Audio()))
      await run(11, live)
      check((await run(17, live)) === 'suspended')
    } finally {
      await run(12, live)
    }
    check((await run(17, live)) === 'closed')
  })
  await verify('worklet parameter and render', async () => {
    const c = offline()
    await run(14, c)
    const data = (await run(15, c)).getChannelData(0)
    check(data.every((v) => v === 0.375))
  })
  await verify('decode rejection', async () => {
    try {
      await run(16, offline(), new ArrayBuffer(4))
    } catch (e) {
      check(e.name === 'EncodingError')
      return
    }
    throw Error('invalid data accepted')
  })
  await verify('loop points', async () => {
    const data = (await run(18, offline())).getChannelData(0)
    for (let i = 1; i < 128; i++) near(data[i], i % 2 ? 0.25 : 0.5)
  })
  await verify('automation capabilities', async () =>
    check(await run(19, offline())),
  )
  for (const [index, error] of [
    'invalidFormat',
    'invalidCoefficients',
    'invalidCoefficients',
    'invalidCoefficients',
    'invalidRange',
    'invalidCurve',
    'invalidTime',
    'invalidRange',
    'invalidRange',
    'invalidRange',
  ].entries()) {
    await verify('validation ' + (20 + index), async () =>
      check((await run(20 + index, offline())) === error),
    )
  }
  await verify('relative envelope', async () => {
    const data = (await run(30, offline())).getChannelData(0)
    near(data[720], 0.5)
    near(data[1200], 1)
    near(data[1920], 0.5, 0.001)
    near(data[2500], 0)
  })
  for (const [id, expected] of [
    [31, 'invalidCurve'],
    [32, 'invalidTime'],
    [33, 'invalidCurve'],
    [34, 'invalidTime'],
    [36, 'invalidFormat'],
  ]) {
    await verify('checked scheduling and format ' + id, async () => {
      let events = 0
      check(
        (await run(
          id,
          id === 34
            ? {
                setValueAtTime() {
                  events++
                },
              }
            : offline(),
        )) === expected,
      )
      check(events === 0)
    })
  }
  await verify('RIFF PCM16 stereo export, clipping and decode', async () => {
    const ctx = offline()
    const file = await run(35, ctx)
    check(file.byteLength === 556)
    const decoded = await run(16, ctx, file)
    check(decoded.numberOfChannels === 2 && decoded.length === 128)
    const [l, r] = [decoded.getChannelData(0), decoded.getChannelData(1)]
    near(l[0], -1)
    near(l[1], 0.5)
    near(l[2], 1)
    near(r[0], 0.25)
    near(r[1], -0.75)
    near(r[2], 0)
  })
  await verify('ended event', async () => {
    let finish
    const ended = new Promise((resolve) => {
      finish = resolve
    })
    await run(37, offline(), finish)
    await ended
  })
  await verify('audio-rate modulation', async () => {
    const data = (await run(38, offline())).getChannelData(0)
    near(data[100], 0.25)
    near(data[600], 0.75)
  })
  await verify('synchronous exceptions release ARC references', async () =>
    check(await run(39, offline())),
  )
  for (const [id, name] of [
    [40, 'NotSupportedError'],
    [41, 'IndexSizeError'],
  ]) {
    await verify('catch ' + name, async () => {
      try {
        await run(id, offline())
      } catch (e) {
        check(e.name === name, e.name)
        return
      }
      throw Error('missing exception')
    })
  }
  await verify('rendered buffer lifetime after await', async () =>
    check(await run(42, offline())),
  )
  await verify('concurrent Swift-only clients', async () => {
    const values = await Promise.all([
      run(43, 44100, 0.5),
      run(43, 48000, 0.25),
    ])
    check(values.every((v) => v === true))
  })
  await verify('cross-context connect fails and recovers', async () =>
    check(await run(44)),
  )
  await verify(
    'ended releases captured source and replaces previous listener',
    async () => {
      await run(45, offline())
      for (let i = 0; i < 100; i++) {
        if ((await run(46)) === true) return
        await new Promise((r) => setTimeout(r, 10))
      }
      throw Error('source retained or callback count incorrect')
    },
  )
  await verify('cancel releases capture before start', async () => {
    await run(47, offline())
    check((await run(46)) === true)
  })
  await verify(
    'automationRate capability matches rendered samples',
    async () => {
      const c = offline()
      const supported = 'automationRate' in c.createGain().gain
      const data = (await run(48, c)).getChannelData(0)
      near(data[80], supported ? 0 : 1)
      near(data[150], 1)
    },
  )
  await verify('invalid factory result is recoverable', async () => {
    check((await run(49, { createGain: () => null })).includes('unsupported'))
    await run(49, offline())
  })
  await verify('media playback, seek and pause', async () => {
    const url = URL.createObjectURL(
      new Blob([await run(35, offline())], { type: 'audio/wav' }),
    )
    try {
      check((await run(50, new Audio(url))) === true)
    } finally {
      URL.revokeObjectURL(url)
    }
  })
  await verify('string port subscription and cancellation', async () => {
    const { port1, port2 } = new MessageChannel()
    try {
      await run(51, port1)
      const reply = new Promise((resolve) => {
        port2.onmessage = (e) => resolve(e.data)
      })
      port2.postMessage('ping')
      check((await reply) === 'ping!')
      check(port1.onmessage === null)
    } finally {
      port1.close()
      port2.close()
    }
  })
  return failures
}
