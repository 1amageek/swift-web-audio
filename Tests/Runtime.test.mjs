import test from 'node:test'
import assert from 'node:assert/strict'
import { bindings } from '../Runtime/web-api.js'

test('scheduled parameter calls preserve receiver and nested frames', () => {
  const { run, imports: web } = bindings()
  const param = {
    setValueAtTime(value, time) {
      assert.equal(
        run(() => 2, ['inner'], []),
        'inner',
      )
      this.event = [value, time]
      return this
    },
  }
  const result = run(
    (value, time) => web.call(2, 3, web.number(value), web.number(time), 0),
    [param, 'setValueAtTime'],
    [0, 0.5],
  )
  assert.equal(result, param)
  assert.deepEqual(param.event, [0, 0.5])
})

test('audio samples survive reuse of Wasm memory', () => {
  const memory = new WebAssembly.Memory({ initial: 1 })
  const { run, imports: web } = bindings(() => memory)
  const buffer = new Float32Array(memory.buffer, 4, 2)
  buffer.set([0.25, -0.5])
  const samples = run(web.floats, [], [4, 2])
  buffer.fill(0)
  assert.deepEqual([...samples], [0.25, -0.5])
})

test('handles survive nested calls and expire on release', () => {
  const host = bindings()
  const obj = {}
  let key
  host.run(() => {
    key = host.imports.retain(2)
    return 0
  }, [obj])
  assert.equal(host.retainedCount, 1)
  assert.equal(
    host.run(() => host.imports.borrow(key)),
    obj,
  )
  host.imports.release(key)
  assert.throws(() => host.run(() => host.imports.borrow(key)), ReferenceError)
  assert.equal(host.retainedCount, 0)
})

test('host records are isolated and parent frames survive exceptions', () => {
  const a = bindings(),
    b = bindings()
  assert.equal(
    a.run(() => {
      const key = a.imports.retain(2)
      assert.throws(() => b.run(() => b.imports.borrow(key)), ReferenceError)
      assert.throws(
        () =>
          a.run(() => {
            throw Error('inner')
          }),
        /inner/,
      )
      a.imports.release(key)
      return 2
    }, ['outer']),
    'outer',
  )
})

test('dynamic UTF-8 is never cached by address, including after memory growth', () => {
  const memory = new WebAssembly.Memory({ initial: 1 })
  const host = bindings(() => memory)
  for (const text of ['世界', '日本']) {
    const bytes = new TextEncoder().encode(text)
    new Uint8Array(memory.buffer).set(bytes)
    assert.equal(
      host.run(() => host.imports.text(0, bytes.length)),
      text,
    )
    memory.grow(1)
  }
})

test('copy respects view boundaries and rejects incorrect sizes', () => {
  const memory = new WebAssembly.Memory({ initial: 1 })
  const host = bindings(() => memory)
  const view = new Uint8Array([1, 2, 3, 4]).subarray(1, 3)
  host.run(() => {
    host.imports.copy(2, 1, 2)
    return 0
  }, [view])
  assert.deepEqual([...new Uint8Array(memory.buffer, 0, 4)], [0, 2, 3, 0])
  for (const size of [1, 3])
    assert.throws(
      () => host.run(() => host.imports.copy(2, 0, size), [view]),
      RangeError,
    )
  assert.throws(
    () => host.run(() => host.imports.copy(2, 65535, 2), [view]),
    RangeError,
  )
})
