import WebBindings

public struct DelayNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var delayTime: AudioParam { AudioParam(reference["delayTime"]) }
}
public struct ConstantSourceNode: ScheduledSource {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var offset: AudioParam { AudioParam(reference["offset"]) }
}
public struct DynamicsCompressorNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var threshold: AudioParam { AudioParam(reference["threshold"]) }
  public var knee: AudioParam { AudioParam(reference["knee"]) }
  public var ratio: AudioParam { AudioParam(reference["ratio"]) }
  public var attack: AudioParam { AudioParam(reference["attack"]) }
  public var release: AudioParam { AudioParam(reference["release"]) }
}
public struct ConvolverNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct ChannelSplitterNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct ChannelMergerNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct IIRFilterNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct AnalyserNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var minDecibels: Double {
    get { reference["minDecibels"].value }
    nonmutating set { reference["minDecibels"] = .num(newValue) }
  }
  public var maxDecibels: Double {
    get { reference["maxDecibels"].value }
    nonmutating set { reference["maxDecibels"] = .num(newValue) }
  }
  public var smoothingTimeConstant: Double {
    get { reference["smoothingTimeConstant"].value }
    nonmutating set { reference["smoothingTimeConstant"] = .num(newValue) }
  }
}
public struct PeriodicWave: AudioObject {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct AudioListener: AudioObject {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var positionX: AudioParam { AudioParam(reference["positionX"]) }
  public var positionY: AudioParam { AudioParam(reference["positionY"]) }
  public var positionZ: AudioParam { AudioParam(reference["positionZ"]) }
  public var forwardX: AudioParam { AudioParam(reference["forwardX"]) }
  public var forwardY: AudioParam { AudioParam(reference["forwardY"]) }
  public var forwardZ: AudioParam { AudioParam(reference["forwardZ"]) }
  public var upX: AudioParam { AudioParam(reference["upX"]) }
  public var upY: AudioParam { AudioParam(reference["upY"]) }
  public var upZ: AudioParam { AudioParam(reference["upZ"]) }
}
public struct PannerNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var positionX: AudioParam { AudioParam(reference["positionX"]) }
  public var positionY: AudioParam { AudioParam(reference["positionY"]) }
  public var positionZ: AudioParam { AudioParam(reference["positionZ"]) }
  public var orientationX: AudioParam { AudioParam(reference["orientationX"]) }
  public var orientationY: AudioParam { AudioParam(reference["orientationY"]) }
  public var orientationZ: AudioParam { AudioParam(reference["orientationZ"]) }
  public var refDistance: Double {
    get { reference["refDistance"].value }
    nonmutating set { reference["refDistance"] = .num(newValue) }
  }
  public var maxDistance: Double {
    get { reference["maxDistance"].value }
    nonmutating set { reference["maxDistance"] = .num(newValue) }
  }
  public var rolloffFactor: Double {
    get { reference["rolloffFactor"].value }
    nonmutating set { reference["rolloffFactor"] = .num(newValue) }
  }
  public var coneInnerAngle: Double {
    get { reference["coneInnerAngle"].value }
    nonmutating set { reference["coneInnerAngle"] = .num(newValue) }
  }
  public var coneOuterAngle: Double {
    get { reference["coneOuterAngle"].value }
    nonmutating set { reference["coneOuterAngle"] = .num(newValue) }
  }
  public var coneOuterGain: Double {
    get { reference["coneOuterGain"].value }
    nonmutating set { reference["coneOuterGain"] = .num(newValue) }
  }
}
public struct MediaElementAudioSourceNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct MediaStreamAudioSourceNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct MediaStreamTrackAudioSourceNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct MediaStreamAudioDestinationNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct AudioWorklet: AudioObject {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
public struct AudioWorkletNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
}
extension OscillatorNode {
  public var detune: AudioParam { AudioParam(reference["detune"]) }
}
extension BiquadFilterNode {
  public var detune: AudioParam { AudioParam(reference["detune"]) }
}
extension BufferSourceNode {
  public var playbackRate: AudioParam { AudioParam(reference["playbackRate"]) }
  public var detune: AudioParam { AudioParam(reference["detune"]) }
  public var loopStart: Double {
    get { reference["loopStart"].value }
    nonmutating set { reference["loopStart"] = .num(newValue) }
  }
  public var loopEnd: Double {
    get { reference["loopEnd"].value }
    nonmutating set { reference["loopEnd"] = .num(newValue) }
  }
}
extension BaseAudioContext {
  public func createConstantSource() -> ConstantSourceNode {
    .init(borrowing: reference.call("createConstantSource"))
  }
  public func createDelay(maxDelayTime: Double = 1) -> DelayNode {
    .init(borrowing: reference.call("createDelay", .num(maxDelayTime)))
  }
  public func createDynamicsCompressor() -> DynamicsCompressorNode {
    .init(borrowing: reference.call("createDynamicsCompressor"))
  }
  public func createConvolver() -> ConvolverNode {
    .init(borrowing: reference.call("createConvolver"))
  }
  public func createPanner() -> PannerNode { .init(borrowing: reference.call("createPanner")) }
  public func createAnalyser() -> AnalyserNode {
    .init(borrowing: reference.call("createAnalyser"))
  }
  public func createChannelSplitter(outputs: Int = 6) -> ChannelSplitterNode {
    .init(borrowing: reference.call("createChannelSplitter", .num(Double(outputs))))
  }
  public func createChannelMerger(inputs: Int = 6) -> ChannelMergerNode {
    .init(borrowing: reference.call("createChannelMerger", .num(Double(inputs))))
  }
  public func createPeriodicWave(
    real: [Float], imaginary: [Float], disableNormalization: Bool = false
  ) throws -> PeriodicWave {
    guard real.count == imaginary.count, real.count >= 2, real.allSatisfy({ $0.isFinite }),
      imaginary.allSatisfy({ $0.isFinite })
    else { throw AudioError.invalidCoefficients }
    let options = JS.record()
    options["disableNormalization"] = .bool(disableNormalization)
    return .init(
      borrowing: reference.call(
        "createPeriodicWave", floatArray(real), floatArray(imaginary), options))
  }
  public func createIIRFilter(feedforward: [Double], feedback: [Double]) throws -> IIRFilterNode {
    guard (1...20).contains(feedforward.count), (1...20).contains(feedback.count),
      feedback[0] != 0, feedforward.contains(where: { $0 != 0 }),
      feedforward.allSatisfy({ $0.isFinite }), feedback.allSatisfy({ $0.isFinite })
    else { throw AudioError.invalidCoefficients }
    func coefficients(_ values: [Double]) -> JS {
      let array = JS.list()
      for value in values { array.call("push", .num(value)) }
      return array
    }
    return .init(
      borrowing: reference.call(
        "createIIRFilter", coefficients(feedforward), coefficients(feedback)))
  }
}
extension OscillatorNode {
  public func setPeriodicWave(_ wave: PeriodicWave) {
    reference.call("setPeriodicWave", wave.reference)
  }
}
extension WaveShaperNode {
  public enum Oversample: String {
    case none
    case twice = "2x"
    case fourTimes = "4x"
  }
  public func setOversample(_ mode: Oversample) { reference["oversample"] = .string(mode.rawValue) }
  public func clearCurve() { reference["curve"] = .none }
}
extension DynamicsCompressorNode {
  public var reduction: Double { reference["reduction"].value }
}
extension ConvolverNode {
  public func setImpulseResponse(_ buffer: AudioBuffer?, normalize: Bool = true) {
    reference["normalize"] = .bool(normalize)
    reference["buffer"] = buffer?.reference ?? .none
  }
}
extension PannerNode {
  public enum Model: String {
    case equalPower = "equalpower"
    case hrtf = "HRTF"
  }
  public enum Distance: String { case linear, inverse, exponential }
  public func setPanningModel(_ model: Model) {
    reference["panningModel"] = .string(model.rawValue)
  }
  public func setDistanceModel(_ model: Distance) {
    reference["distanceModel"] = .string(model.rawValue)
  }
}
