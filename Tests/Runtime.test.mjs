import test from 'node:test'
import assert from 'node:assert/strict'
import { bindings } from '../Runtime/web-api.js'

test('scheduled parameter calls preserve receiver and nested frames', () => {
  const { run, imports: web } = bindings()
  const param = {
    setValueAtTime(value, time) {
      assert.equal(run(() => 2, ['inner'], []), 'inner')
      this.event = [value, time]
      return this
    },
  }
  const result = run((value, time) =>
    web.call(2, 3, web.number(value), web.number(time), 0),
    [param, 'setValueAtTime'], [0, 0.5])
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
