import WebAudio
import WebBindings

// One synchronous reactor. Return promises to the host, which drives the next call.
nonisolated(unsafe) private var held: AudioHandle<GainNode>?

@_cdecl("exercise")
public func exercise(_ operation: Int32) -> Int32 {
  do { return try run(operation).id } catch let error as AudioError {
    return JS.string(String(describing: error)).id
  } catch { return JS.text("unexpected").id }
}

private func run(_ operation: Int32) throws -> JS {
  let value = JS.argument(0)
  let ctx = OfflineAudioContext(borrowing: value)
  let live = AudioContext(borrowing: value)
  switch operation {
  case 0:
    let context = try OfflineAudioContext(channels: 2, length: 4800, sampleRate: 48000)
    let source = context.createConstantSource()
    let gain = context.createGain()
    let merge = context.createChannelMerger(inputs: 2)
    source.offset.value = 0.5
    source.connect(gain).connect(merge, output: 0, input: 1).connect(context.destination)
    gain.gain.setValueAtTime(0, at: 0.01)
    gain.gain.linearRampToValueAtTime(1, at: 0.03)
    gain.gain.setValueAtTime(0, at: 0.06)
    gain.gain.cancelScheduledValues(from: 0.05)
    source.start(at: 0.01)
    source.stop(at: 0.08)
    return context.startRendering()
  case 1:
    let buffer = ctx.createBuffer(channels: 2, length: 480, sampleRate: ctx.sampleRate)
    try buffer.write([0.125, -0.25, 0.75], channel: 1, offset: 12)
    guard try buffer.read(channel: 1, offset: 12, count: 3) == [0.125, -0.25, 0.75],
      try buffer.read(channel: 0, offset: 480).isEmpty, buffer.numberOfChannels == 2,
      buffer.sampleRate == 48000, buffer.duration == 0.01
    else { return .none }
    let player = ctx.createBufferSource()
    player.setBuffer(buffer)
    player.playbackRate.value = 1
    player.detune.value = 0
    let split = ctx.createChannelSplitter(outputs: 2)
    let delay = ctx.createDelay(maxDelayTime: 0.5)
    delay.delayTime.value = 0.01
    player.connect(split).connect(delay, output: 1).connect(ctx.destination)
    player.start(at: 0, offset: 0.00025, duration: 0.005)
    return ctx.startRendering()
  case 2:
    let osc = ctx.createOscillator()
    let wave = try ctx.createPeriodicWave(
      real: [0, 0], imaginary: [0, 1], disableNormalization: true)
    osc.setPeriodicWave(wave)
    osc.frequency.value = 1000
    osc.detune.value = 0
    let pan = ctx.createStereoPanner()
    pan.pan.value = -1
    osc.connect(pan).connect(ctx.destination)
    osc.start(at: 0)
    osc.stop(at: 0.05)
    return ctx.startRendering()
  case 3:
    let result = JS.record()
    let filter = ctx.createBiquadFilter()
    for type in BiquadFilterNode.Filter.allCases {
      filter.setFilter(type)
      guard filter.reference["type"].same(.string(type.rawValue)) else { return .none }
    }
    filter.setFilter(.lowpass)
    filter.frequency.value = 500
    filter.q.value = 0
    filter.gain.value = 0
    filter.detune.value = 0
    let band = filter.frequencyResponse(at: [0, 20000])
    result["low"] = .num(Double(band.magnitude[0]))
    result["high"] = .num(Double(band.magnitude[1]))
    let iir = try ctx.createIIRFilter(feedforward: [0.5], feedback: [1])
    let response = iir.frequencyResponse(at: [200])
    result["magnitude"] = .num(Double(response.magnitude[0]))
    result["phase"] = .num(Double(response.phase[0]))
    let analyser = ctx.createAnalyser()
    try analyser.setFFTSize(64)
    analyser.smoothingTimeConstant = 0
    analyser.minDecibels = -120
    analyser.maxDecibels = -10
    result["fft"] = .bool(
      analyser.frequencyBinCount == 32 && analyser.samples(.time).count == 64
        && analyser.bytes(.frequency).count == 32 && analyser.bytes(.time).count == 64
        && analyser.samples(.frequency).count == 32)
    return result
  case 4:
    let impulse = ctx.createBuffer(channels: 1, length: 128, sampleRate: ctx.sampleRate)
    try impulse.write([0.5], channel: 0)
    let reverb = ctx.createConvolver()
    reverb.setImpulseResponse(impulse, normalize: false)
    let source = ctx.createConstantSource()
    let shape = ctx.createWaveShaper()
    shape.setCurve([-1, 0, 1])
    shape.setOversample(.none)
    source.connect(shape).connect(reverb).connect(ctx.destination)
    source.start(at: 0)
    return ctx.startRendering()
  case 5:
    let p = ctx.createPanner()
    p.setDistanceModel(.inverse)
    p.setPanningModel(.equalPower)
    p.positionX.value = 2
    p.orientationY.value = -1
    p.rolloffFactor = 0.5
    p.coneInnerAngle = 45
    p.coneOuterAngle = 120
    p.coneOuterGain = 0.25
    if ctx.listener.reference["positionX"].present { ctx.listener.positionX.value = -2 }
    let c = ctx.createDynamicsCompressor()
    c.threshold.value = -30
    c.knee.value = 12
    c.ratio.value = 4
    c.attack.value = 0.01
    c.release.value = 0.1
    p.connect(c).connect(ctx.destination)
    p.disconnect(c)
    c.disconnect()
    return .bool(
      c.threshold.value == -30 && p.positionX.value == 2 && p.coneOuterGain == 0.25
        && c.reduction.isFinite)
  case 6:
    let gain = ctx.createGain()
    gain.channelCount = 1
    gain.setChannelMode(.explicit)
    gain.setChannelInterpretation(.discrete)
    let lfo = ctx.createConstantSource()
    lfo.connect(gain.gain)
    lfo.disconnect(gain.gain)
    held = gain.retain()
    return gain.reference
  case 7:
    guard let node = held?.borrow() else { return .none }
    node.gain.value = 0.375
    held = nil
    return node.reference
  case 8:
    let s = ctx.createConstantSource()
    let g = ctx.createGain()
    s.connect(g).connect(ctx.destination)
    try g.gain.setValueCurveAtTime([0, 1, 0], at: 0, duration: 0.02)
    g.gain.setValueAtTime(0.25, at: 0.03)
    g.gain.exponentialRampToValueAtTime(1, at: 0.05)
    g.gain.setTargetAtTime(0, at: 0.06, timeConstant: 0.01)
    s.start(at: 0)
    return ctx.startRendering()
  case 9: return AudioContext(latency: .interactive).reference
  case 10: return live.resume()
  case 11: return live.suspend()
  case 12: return live.close()
  case 13:
    let dest = live.createMediaStreamDestination()
    let input = live.createMediaStreamSource(dest.stream)
    let track = dest.stream.call("getAudioTracks").call("at", .num(0))
    let single = live.createMediaStreamTrackSource(track)
    let element = live.createMediaElementSource(JS.argument(1))
    track.call("stop")
    return .bool(
      element.numberOfOutputs == 1 && input.numberOfInputs == 0
        && (single?.numberOfOutputs ?? 1) == 1)
  case 14: return ctx.audioWorklet?.addModule("/processor.js") ?? .none
  case 15:
    let node = ctx.createWorkletNode("constant")
    guard let level = node.parameter("level"), node.parameter("absent") == nil, node.port.present
    else { return .none }
    level.value = 0.375
    node.connect(ctx.destination)
    return ctx.startRendering()
  case 16: return ctx.decodeAudioData(JS.argument(1))
  case 17: return .string(live.state.rawValue)
  case 18:
    let s = ctx.createBufferSource()
    let buffer = ctx.createBuffer(channels: 1, length: 4, sampleRate: ctx.sampleRate)
    try buffer.write([0, 0.25, 0.5, 0], channel: 0)
    s.setBuffer(buffer, loop: true)
    s.loopStart = 1 / ctx.sampleRate
    s.loopEnd = 3 / ctx.sampleRate
    s.connect(ctx.destination)
    s.start(at: 0)
    return ctx.startRendering()
  case 19:
    let param = ctx.createGain().gain
    return .bool(
      param.defaultValue == 1 && param.minValue < 0 && param.maxValue > 1
        && param.cancelAndHold(at: 0) == param.reference["cancelAndHoldAtTime"].present)
  case 20: return try OfflineAudioContext(channels: 0, length: 1, sampleRate: 48000).reference
  case 21: return try ctx.createIIRFilter(feedforward: [0], feedback: [1]).reference
  case 22: return try ctx.createIIRFilter(feedforward: [1], feedback: [0]).reference
  case 23: return try ctx.createPeriodicWave(real: [0], imaginary: []).reference
  case 24: try ctx.createAnalyser().setFFTSize(33)
  case 25: try ctx.createGain().gain.setValueCurveAtTime([0, .nan], at: 0, duration: 1)
  case 26: try ctx.createGain().gain.setValueCurveAtTime([0, 1], at: 0, duration: 0)
  case 27:
    try ctx.createBuffer(channels: 1, length: 1, sampleRate: 48000).write([1, 2], channel: 0)
  case 28: _ = try ctx.createBuffer(channels: 1, length: 1, sampleRate: 48000).read(channel: -1)
  case 29:
    _ = try ctx.createBuffer(channels: 1, length: 1, sampleRate: 48000).read(
      channel: 0, offset: Int.min)
  case 30:
    let source = ctx.createConstantSource()
    let gain = ctx.createGain()
    source.connect(gain).connect(ctx.destination)
    let envelope = try AudioEnvelope(
      initial: 0,
      segments: [
        .linear(to: 1, seconds: 0.01), .hold(seconds: 0.01), .exponential(to: 0.25, seconds: 0.02),
      ])
    let end = try envelope.schedule(on: gain.gain, at: 0.01)
    source.start(at: 0)
    source.stop(at: end)
    return ctx.startRendering()
  case 31:
    _ = try AudioEnvelope(
      initial: 0, segments: [.linear(to: 1, seconds: 0.5), .exponential(to: 0, seconds: 0.1)])
  case 32: _ = try AudioEnvelope(initial: 1, segments: [.hold(seconds: -1)])
  case 33: _ = try AudioEnvelope(initial: 1, segments: [.linear(to: .nan, seconds: 1)])
  case 34:
    let envelope = try AudioEnvelope(initial: 1, segments: [.hold(seconds: 0.1)])
    try envelope.schedule(on: AudioParam(borrowing: value), at: Double.greatestFiniteMagnitude)
  case 35:
    let buffer = ctx.createBuffer(channels: 2, length: 128, sampleRate: 48000)
    try buffer.write([-2, 0.5, 1.5], channel: 0)
    try buffer.write([0.25, -0.75, 0], channel: 1)
    let bytes = try buffer.wavePCM16()
    let array = JS.list()
    for byte in bytes { array.call("push", .num(Double(byte))) }
    return JS.new("Uint8Array", array)["buffer"]
  case 36: _ = try ctx.createBuffer(channels: 3, length: 1, sampleRate: 48000).wavePCM16()
  case 37:
    let osc = ctx.createOscillator()
    osc.setWaveform(.square)
    osc.onEnded(JS.argument(1))
    osc.connect(ctx.destination)
    osc.start(at: 0)
    osc.stop(at: 0.02)
    return ctx.startRendering()
  case 38:
    let src = ctx.createConstantSource()
    let gain = ctx.createGain()
    let mod = ctx.createConstantSource()
    mod.offset.value = 0.5
    gain.gain.value = 0.25
    mod.connect(gain.gain)
    src.connect(gain).connect(ctx.destination)
    mod.start(at: 0.01)
    src.start(at: 0)
    return ctx.startRendering()
  default: break
  }
  return .none
}
