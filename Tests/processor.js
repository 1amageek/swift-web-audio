class Constant extends AudioWorkletProcessor {
  static get parameterDescriptors() {
    return [{ name: 'level', defaultValue: 0 }]
  }
  process(_, outputs, params) {
    for (const channel of outputs[0]) channel.fill(params.level[0])
    return true
  }
}
registerProcessor('constant', Constant)
