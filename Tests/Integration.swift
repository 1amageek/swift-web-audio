import JavaScriptEventLoop
import JavaScriptKit
@_spi(Interop) import WebAudio

@main @MainActor enum Integration {
  static func main() {}
  static weak var observed: OscillatorNode?
  static var endedCount = 0
  static var held: GainNode?
  static func exercise(_ operation: Int32) {
    if operation == -1 {
      JavaScriptEventLoop.installGlobalExecutor()
      return
    }
    let request = JSObject.global.testCall.object!
    Task { @MainActor in
      do {
        let result = try await run(operation, request.args.object!)
        _ = request.resolve!(result)
      } catch let AudioError.browser(name, message) {
        let error = JSObject()
        error.name = name.jsValue
        error.message = message.jsValue
        _ = request.reject!(error)
      } catch let error as AudioError {
        _ = request.resolve!(String(describing: error))
      } catch { _ = request.reject!(String(describing: error)) }
    }
  }
  static func run(_ operation: Int32, _ args: JSObject) async throws -> JSValue {
    let value = args[0].object ?? JSObject()
    let ctx = OfflineAudioContext(value)
    let live = AudioContext(value)
    switch operation {
    case 0:
      let context = try OfflineAudioContext(channels: 2, length: 4800, sampleRate: 48000)
      let source = try context.createConstantSource()
      let gain = try context.createGain()
      let merge = try context.createChannelMerger(inputs: 2)
      try source.offset.setValue(0.5)
      try source.connect(gain).connect(merge, output: 0, input: 1).connect(context.destination)
      try gain.gain.setValueAtTime(0, at: 0.01)
      try gain.gain.linearRampToValueAtTime(1, at: 0.03)
      try gain.gain.setValueAtTime(0, at: 0.06)
      try gain.gain.cancelScheduledValues(from: 0.05)
      try source.start(at: 0.01)
      try source.stop(at: 0.08)
      return try await context.startRendering().reference.jsValue
    case 1:
      let buffer = try ctx.createBuffer(channels: 2, length: 480, sampleRate: ctx.sampleRate)
      try buffer.write([0.125, -0.25, 0.75], channel: 1, offset: 12)
      guard try buffer.read(channel: 1, offset: 12, count: 3) == [0.125, -0.25, 0.75],
        try buffer.read(channel: 0, offset: 480).isEmpty, buffer.numberOfChannels == 2,
        buffer.sampleRate == 48000, buffer.duration == 0.01
      else { return .undefined }
      let player = try ctx.createBufferSource()
      try player.setBuffer(buffer)
      try player.playbackRate.setValue(1)
      try player.detune.setValue(0)
      let split = try ctx.createChannelSplitter(outputs: 2)
      let delay = try ctx.createDelay(maxDelayTime: 0.5)
      try delay.delayTime.setValue(0.01)
      try player.connect(split).connect(delay, output: 1).connect(ctx.destination)
      try player.start(at: 0, offset: 0.00025, duration: 0.005)
      return try await ctx.startRendering().reference.jsValue
    case 2:
      let osc = try ctx.createOscillator()
      let wave = try ctx.createPeriodicWave(
        real: [0, 0], imaginary: [0, 1], disableNormalization: true)
      try osc.setPeriodicWave(wave)
      try osc.frequency.setValue(1000)
      try osc.detune.setValue(0)
      let pan = try ctx.createStereoPanner()
      try pan.pan.setValue(-1)
      try osc.connect(pan).connect(ctx.destination)
      try osc.start(at: 0)
      try osc.stop(at: 0.05)
      return try await ctx.startRendering().reference.jsValue
    case 3:
      let result = JSObject()
      let filter = try ctx.createBiquadFilter()
      for type in BiquadFilterNode.Filter.allCases {
        try filter.setFilter(type)
        guard filter.reference["type"].string == type.rawValue else { return .undefined }
      }
      try filter.setFilter(.lowpass)
      try filter.frequency.setValue(500)
      try filter.q.setValue(0)
      try filter.gain.setValue(0)
      try filter.detune.setValue(0)
      let band = try filter.frequencyResponse(at: [0, 20000])
      result["low"] = .number(Double(band.magnitude[0]))
      result["high"] = .number(Double(band.magnitude[1]))
      let iir = try ctx.createIIRFilter(feedforward: [0.5], feedback: [1])
      let response = try iir.frequencyResponse(at: [200])
      result["magnitude"] = .number(Double(response.magnitude[0]))
      result["phase"] = .number(Double(response.phase[0]))
      let analyser = try ctx.createAnalyser()
      try analyser.setFFTSize(64)
      try analyser.setSmoothingTimeConstant(0)
      try analyser.setMinDecibels(-120)
      try analyser.setMaxDecibels(-10)
      result["fft"] = try .boolean(
        analyser.frequencyBinCount == 32 && analyser.samples(.time).count == 64
          && analyser.bytes(.frequency).count == 32 && analyser.bytes(.time).count == 64
          && analyser.samples(.frequency).count == 32)
      return result.jsValue
    case 4:
      let impulse = try ctx.createBuffer(channels: 1, length: 128, sampleRate: ctx.sampleRate)
      try impulse.write([0.5], channel: 0)
      let reverb = try ctx.createConvolver()
      try reverb.setImpulseResponse(impulse, normalize: false)
      let source = try ctx.createConstantSource()
      let shape = try ctx.createWaveShaper()
      try shape.setCurve([-1, 0, 1])
      try shape.setOversample(.none)
      try source.connect(shape).connect(reverb).connect(ctx.destination)
      try source.start(at: 0)
      return try await ctx.startRendering().reference.jsValue
    case 5:
      let p = try ctx.createPanner()
      try p.setDistanceModel(.inverse)
      try p.setPanningModel(.equalPower)
      try p.positionX.setValue(2)
      try p.orientationY.setValue(-1)
      try p.setRolloffFactor(0.5)
      try p.setConeInnerAngle(45)
      try p.setConeOuterAngle(120)
      try p.setConeOuterGain(0.25)
      if ctx.listener.reference["positionX"].object != nil {
        try ctx.listener.positionX?.setValue(-2)
      }
      let c = try ctx.createDynamicsCompressor()
      try c.threshold.setValue(-30)
      try c.knee.setValue(12)
      try c.ratio.setValue(4)
      try c.attack.setValue(0.01)
      try c.release.setValue(0.1)
      try p.connect(c).connect(ctx.destination)
      try p.disconnect(c)
      try c.disconnect()
      return .boolean(
        c.threshold.value == -30 && p.positionX.value == 2 && p.coneOuterGain == 0.25
          && c.reduction.isFinite)
    case 6:
      let gain = try ctx.createGain()
      try gain.setChannelCount(1)
      try gain.setChannelMode(.explicit)
      try gain.setChannelInterpretation(.discrete)
      let lfo = try ctx.createConstantSource()
      try lfo.connect(gain.gain)
      try lfo.disconnect(gain.gain)
      held = gain
      return gain.reference.jsValue
    case 7:
      guard let node = held else { return .undefined }
      try node.gain.setValue(0.375)
      held = nil
      return node.reference.jsValue
    case 8:
      let s = try ctx.createConstantSource()
      let g = try ctx.createGain()
      try s.connect(g).connect(ctx.destination)
      try g.gain.setValueCurveAtTime([0, 1, 0], at: 0, duration: 0.02)
      try g.gain.setValueAtTime(0.25, at: 0.03)
      try g.gain.exponentialRampToValueAtTime(1, at: 0.05)
      try g.gain.setTargetAtTime(0, at: 0.06, timeConstant: 0.01)
      try s.start(at: 0)
      return try await ctx.startRendering().reference.jsValue
    case 9: return try AudioContext(latency: .interactive).reference.jsValue
    case 10:
      try await live.resume()
      return .undefined
    case 11:
      try await live.suspend()
      return .undefined
    case 12:
      try await live.close()
      return .undefined
    case 13:
      let dest = try live.createMediaStreamDestination()
      let input = try live.createMediaStreamSource(dest.stream)
      let track = try dest.stream.audioTracks()[0]
      let single = try live.createMediaStreamTrackSource(track)
      let element = try live.createMediaElementSource(MediaElement(args[1].object!))
      try track.stop()
      return .boolean(
        element.numberOfOutputs == 1 && input.numberOfInputs == 0
          && (single?.numberOfOutputs ?? 1) == 1)
    case 14:
      try await ctx.audioWorklet?.addModule("/processor.js")
      return .undefined
    case 15:
      let node = try ctx.createWorkletNode("constant")
      guard let level = try node.parameter("level"), try node.parameter("absent") == nil,
        node.port === node.port
      else { return .undefined }
      try level.setValue(0.375)
      try node.connect(ctx.destination)
      return try await ctx.startRendering().reference.jsValue
    case 16:
      let array = JSObject.global.Uint8Array.object!.new(args[1])
      let bytes = JSTypedArray<UInt8>(unsafelyWrapping: array).withUnsafeBytes { Array($0) }
      return try await ctx.decodeAudioData(bytes).reference.jsValue
    case 17: return .string(live.state.rawValue)
    case 18:
      let s = try ctx.createBufferSource()
      let buffer = try ctx.createBuffer(channels: 1, length: 4, sampleRate: ctx.sampleRate)
      try buffer.write([0, 0.25, 0.5, 0], channel: 0)
      try s.setBuffer(buffer, loop: true)
      try s.setLoopStart(1 / ctx.sampleRate)
      try s.setLoopEnd(3 / ctx.sampleRate)
      try s.connect(ctx.destination)
      try s.start(at: 0)
      return try await ctx.startRendering().reference.jsValue
    case 19:
      let param = try ctx.createGain().gain
      return try .boolean(
        param.defaultValue == 1 && param.minValue < 0 && param.maxValue > 1
          && param.cancelAndHold(at: 0) == (param.reference["cancelAndHoldAtTime"].object != nil))
    case 20:
      return try OfflineAudioContext(channels: 0, length: 1, sampleRate: 48000).reference.jsValue
    case 21: return try ctx.createIIRFilter(feedforward: [0], feedback: [1]).reference.jsValue
    case 22: return try ctx.createIIRFilter(feedforward: [1], feedback: [0]).reference.jsValue
    case 23: return try ctx.createPeriodicWave(real: [0], imaginary: []).reference.jsValue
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
      let source = try ctx.createConstantSource()
      let gain = try ctx.createGain()
      try source.connect(gain).connect(ctx.destination)
      let envelope = try AudioEnvelope(
        initial: 0,
        segments: [
          .linear(to: 1, seconds: 0.01), .hold(seconds: 0.01),
          .exponential(to: 0.25, seconds: 0.02),
        ])
      let end = try envelope.schedule(on: gain.gain, at: 0.01)
      try source.start(at: 0)
      try source.stop(at: end)
      return try await ctx.startRendering().reference.jsValue
    case 31:
      _ = try AudioEnvelope(
        initial: 0, segments: [.linear(to: 1, seconds: 0.5), .exponential(to: 0, seconds: 0.1)])
    case 32: _ = try AudioEnvelope(initial: 1, segments: [.hold(seconds: -1)])
    case 33: _ = try AudioEnvelope(initial: 1, segments: [.linear(to: .nan, seconds: 1)])
    case 34:
      let envelope = try AudioEnvelope(initial: 1, segments: [.hold(seconds: 0.1)])
      try envelope.schedule(on: AudioParam(value), at: Double.greatestFiniteMagnitude)
    case 35:
      let buffer = try ctx.createBuffer(channels: 2, length: 128, sampleRate: 48000)
      try buffer.write([-2, 0.5, 1.5], channel: 0)
      try buffer.write([0.25, -0.75, 0], channel: 1)
      let bytes = try buffer.wavePCM16()
      return JSTypedArray<UInt8>(bytes).jsObject.buffer
    case 36: _ = try ctx.createBuffer(channels: 3, length: 1, sampleRate: 48000).wavePCM16()
    case 37:
      let osc = try ctx.createOscillator()
      try osc.setWaveform(.square)
      try osc.onEnded { _ = args[1].object!() }
      try osc.connect(ctx.destination)
      try osc.start(at: 0)
      try osc.stop(at: 0.02)
      return try await ctx.startRendering().reference.jsValue
    case 38:
      let src = try ctx.createConstantSource()
      let gain = try ctx.createGain()
      let mod = try ctx.createConstantSource()
      try mod.offset.setValue(0.5)
      try gain.gain.setValue(0.25)
      try mod.connect(gain.gain)
      try src.connect(gain).connect(ctx.destination)
      try mod.start(at: 0.01)
      try src.start(at: 0)
      return try await ctx.startRendering().reference.jsValue
    case 39:
      let source = try ctx.createOscillator()
      try source.start()
      for _ in 0..<3 {
        weak var wrapper: GainNode?
        weak var reference: JSObject?
        do {
          let node = try ctx.createGain()
          wrapper = node
          reference = node.reference
          defer { withExtendedLifetime(node) {} }
          try source.start()
          return .boolean(false)
        } catch AudioError.browser(name: "InvalidStateError", message: _) {}
        guard wrapper == nil, reference == nil else { return .boolean(false) }
      }
      return .boolean(true)
    case 40: _ = try OfflineAudioContext(channels: 1, length: 128, sampleRate: 1)
    case 41: try ctx.createAnalyser().setMinDecibels(1)
    case 42:
      let source = try ctx.createConstantSource()
      try source.connect(ctx.destination)
      try source.start()
      let buffer = try await ctx.startRendering()
      return .boolean(try buffer.read(channel: 0, offset: 50, count: 32).allSatisfy { $0 == 1 })
    case 43:
      return .boolean(try await renderPulse(rate: args[0].number!, amplitude: args[1].number!))
    case 44: return .boolean(try checkContextBoundary())
    case 45:
      let source = try ctx.createOscillator()
      observed = source
      endedCount = 0
      try source.onEnded { endedCount += 10 }
      try source.onEnded {
        try? source.disconnect()
        endedCount += 1
      }
      try source.connect(ctx.destination)
      try source.start()
      try source.stop(at: 0.01)
      _ = try await ctx.startRendering()
    case 46: return .boolean(observed == nil && endedCount == 1)
    case 47:
      let source = try ctx.createOscillator()
      observed = source
      try source.onEnded {
        try? source.disconnect()
        endedCount += 10
      }
      try source.cancelOnEnded()
    case 48:
      let gain = try ctx.createGain()
      let param = gain.gain
      let supported = param.supportsAutomationRate
      do {
        try param.setAutomationRate(.control)
        guard supported else { return .boolean(false) }
      } catch AudioError.unsupported("automationRate") {
        guard !supported, !param.supportsAutomationRate else { return .boolean(false) }
      }
      try param.setValueAtTime(0, at: 0)
      try param.setValueAtTime(1, at: 64 / ctx.sampleRate)
      let source = try ctx.createConstantSource()
      try source.connect(gain).connect(ctx.destination)
      try source.start()
      return try await ctx.startRendering().reference.jsValue
    case 49: _ = try ctx.createGain()
    case 50:
      let element = MediaElement(value)
      try element.setPlaybackRate(0.75)
      try element.seek(to: 0)
      try await element.play()
      try element.pause()
      return .boolean(element.paused && element.playbackRate == 0.75 && element.duration > 0)
    case 51:
      let port = AudioMessagePort(value)
      try port.onMessage { message in
        try? port.post(message + "!")
        try? port.cancelOnMessage()
      }
    default: break
    }
    return .undefined
  }
}
@_cdecl("exercise") @MainActor public func exercise(_ operation: Int32) {
  Integration.exercise(operation)
}
