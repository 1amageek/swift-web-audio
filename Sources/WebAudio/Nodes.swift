import JavaScriptKit

public final class DelayNode: AudioNode {
  public var delayTime: AudioParam { param("delayTime") }
}
public final class ConstantSourceNode: ScheduledSource {
  public var offset: AudioParam { param("offset") }
}
public final class DynamicsCompressorNode: AudioNode {
  public var threshold: AudioParam { param("threshold") }
  public var knee: AudioParam { param("knee") }
  public var ratio: AudioParam { param("ratio") }
  public var attack: AudioParam { param("attack") }
  public var release: AudioParam { param("release") }
}
public final class ConvolverNode: AudioNode {
}
public final class ChannelSplitterNode: AudioNode {
}
public final class ChannelMergerNode: AudioNode {
}
public final class IIRFilterNode: FrequencyFilter {
}
public final class AnalyserNode: AudioNode {
  public var minDecibels: Double { number("minDecibels") }
  public func setMinDecibels(_ value: Double) throws { try set("minDecibels", value) }
  public var maxDecibels: Double { number("maxDecibels") }
  public func setMaxDecibels(_ value: Double) throws { try set("maxDecibels", value) }
  public var smoothingTimeConstant: Double { number("smoothingTimeConstant") }
  public func setSmoothingTimeConstant(_ value: Double) throws {
    try set("smoothingTimeConstant", value)
  }
}
public final class PeriodicWave: AudioObject {
}
public final class AudioListener: AudioObject {
  public var positionX: AudioParam? { reference["positionX"].object.map(AudioParam.init) }
  public var positionY: AudioParam? { reference["positionY"].object.map(AudioParam.init) }
  public var positionZ: AudioParam? { reference["positionZ"].object.map(AudioParam.init) }
  public var forwardX: AudioParam? { reference["forwardX"].object.map(AudioParam.init) }
  public var forwardY: AudioParam? { reference["forwardY"].object.map(AudioParam.init) }
  public var forwardZ: AudioParam? { reference["forwardZ"].object.map(AudioParam.init) }
  public var upX: AudioParam? { reference["upX"].object.map(AudioParam.init) }
  public var upY: AudioParam? { reference["upY"].object.map(AudioParam.init) }
  public var upZ: AudioParam? { reference["upZ"].object.map(AudioParam.init) }
}
public final class PannerNode: AudioNode {
  public var positionX: AudioParam { param("positionX") }
  public var positionY: AudioParam { param("positionY") }
  public var positionZ: AudioParam { param("positionZ") }
  public var orientationX: AudioParam { param("orientationX") }
  public var orientationY: AudioParam { param("orientationY") }
  public var orientationZ: AudioParam { param("orientationZ") }
  public var refDistance: Double { number("refDistance") }
  public func setRefDistance(_ value: Double) throws { try set("refDistance", value) }
  public var maxDistance: Double { number("maxDistance") }
  public func setMaxDistance(_ value: Double) throws { try set("maxDistance", value) }
  public var rolloffFactor: Double { number("rolloffFactor") }
  public func setRolloffFactor(_ value: Double) throws { try set("rolloffFactor", value) }
  public var coneInnerAngle: Double { number("coneInnerAngle") }
  public func setConeInnerAngle(_ value: Double) throws { try set("coneInnerAngle", value) }
  public var coneOuterAngle: Double { number("coneOuterAngle") }
  public func setConeOuterAngle(_ value: Double) throws { try set("coneOuterAngle", value) }
  public var coneOuterGain: Double { number("coneOuterGain") }
  public func setConeOuterGain(_ value: Double) throws { try set("coneOuterGain", value) }
}
public final class MediaElementAudioSourceNode: AudioNode {
}
public final class MediaStreamAudioSourceNode: AudioNode {
}
public final class MediaStreamTrackAudioSourceNode: AudioNode {
}
public final class MediaStreamAudioDestinationNode: AudioNode {
}
public final class AudioWorklet: AudioObject {
}
public final class AudioWorkletNode: AudioNode {
  public private(set) lazy var port = AudioMessagePort(reference.port.object!)
}
extension OscillatorNode {
  public var detune: AudioParam { param("detune") }
}
extension BiquadFilterNode {
  public var detune: AudioParam { param("detune") }
}
extension BufferSourceNode {
  public var playbackRate: AudioParam { param("playbackRate") }
  public var detune: AudioParam { param("detune") }
  public var loopStart: Double { number("loopStart") }
  public func setLoopStart(_ value: Double) throws { try set("loopStart", value) }
  public var loopEnd: Double { number("loopEnd") }
  public func setLoopEnd(_ value: Double) throws { try set("loopEnd", value) }
}
extension BaseAudioContext {
  public func createGain() throws -> GainNode {
    try .init(call("createGain").requireObject("createGain"))
  }
  public func createOscillator() throws -> OscillatorNode {
    try .init(call("createOscillator").requireObject("createOscillator"))
  }
  public func createStereoPanner() throws -> StereoPannerNode {
    try .init(call("createStereoPanner").requireObject("createStereoPanner"))
  }
  public func createWaveShaper() throws -> WaveShaperNode {
    try .init(call("createWaveShaper").requireObject("createWaveShaper"))
  }
  public func createBiquadFilter() throws -> BiquadFilterNode {
    try .init(call("createBiquadFilter").requireObject("createBiquadFilter"))
  }
  public func createBufferSource() throws -> BufferSourceNode {
    try .init(call("createBufferSource").requireObject("createBufferSource"))
  }
  public func createConstantSource() throws -> ConstantSourceNode {
    try .init(call("createConstantSource").requireObject("createConstantSource"))
  }
  public func createDynamicsCompressor() throws -> DynamicsCompressorNode {
    try .init(call("createDynamicsCompressor").requireObject("createDynamicsCompressor"))
  }
  public func createConvolver() throws -> ConvolverNode {
    try .init(call("createConvolver").requireObject("createConvolver"))
  }
  public func createPanner() throws -> PannerNode {
    try .init(call("createPanner").requireObject("createPanner"))
  }
  public func createAnalyser() throws -> AnalyserNode {
    try .init(call("createAnalyser").requireObject("createAnalyser"))
  }
  public func createDelay(maxDelayTime: Double = 1) throws -> DelayNode {
    try .init(call("createDelay", maxDelayTime).requireObject("createDelay"))
  }
  public func createChannelSplitter(outputs: Int = 6) throws -> ChannelSplitterNode {
    try .init(call("createChannelSplitter", outputs).requireObject("createChannelSplitter"))
  }
  public func createChannelMerger(inputs: Int = 6) throws -> ChannelMergerNode {
    try .init(call("createChannelMerger", inputs).requireObject("createChannelMerger"))
  }
  public func createPeriodicWave(
    real: [Float], imaginary: [Float], disableNormalization: Bool = false
  ) throws -> PeriodicWave {
    guard real.count == imaginary.count, real.count >= 2, real.allSatisfy({ $0.isFinite }),
      imaginary.allSatisfy({ $0.isFinite })
    else { throw AudioError.invalidCoefficients }
    let options = JSObject()
    options.disableNormalization = disableNormalization.jsValue
    return try .init(
      call("createPeriodicWave", JSTypedArray<Float>(real), JSTypedArray<Float>(imaginary), options)
        .requireObject("createPeriodicWave"))
  }
  public func createIIRFilter(feedforward: [Double], feedback: [Double]) throws -> IIRFilterNode {
    guard (1...20).contains(feedforward.count), (1...20).contains(feedback.count), feedback[0] != 0,
      feedforward.contains(where: { $0 != 0 }), feedforward.allSatisfy({ $0.isFinite }),
      feedback.allSatisfy({ $0.isFinite })
    else { throw AudioError.invalidCoefficients }
    return try .init(
      call("createIIRFilter", JSTypedArray<Double>(feedforward), JSTypedArray<Double>(feedback))
        .requireObject("createIIRFilter"))
  }
}
extension DynamicsCompressorNode {
  public var reduction: Double { number("reduction") }
}
extension ConvolverNode {
  public func setImpulseResponse(_ buffer: AudioBuffer?, normalize: Bool = true) throws {
    try set("normalize", normalize)
    try set("buffer", buffer?.reference.jsValue ?? .null)
  }
}
extension PannerNode {
  public enum Model: String {
    case equalPower = "equalpower"
    case hrtf = "HRTF"
  }
  public enum Distance: String { case linear, inverse, exponential }
  public func setPanningModel(_ model: Model) throws { try set("panningModel", model.rawValue) }
  public func setDistanceModel(_ model: Distance) throws {
    try set("distanceModel", model.rawValue)
  }
}
