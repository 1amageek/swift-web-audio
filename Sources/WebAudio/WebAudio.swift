import WebBindings

@_extern(wasm, module: "web", name: "floats")
private func copyFloats(_ ptr: UnsafePointer<Float>, _ count: Int32) -> Int32

func floatArray(_ samples: [Float]) -> JS {
  if samples.isEmpty { return JS.new("Float32Array", .num(0)) }
  return samples.withUnsafeBufferPointer { buffer in
    JS(id: copyFloats(buffer.baseAddress!, Int32(buffer.count)))
  }
}

/// Web Audio time is expressed in seconds on the owning context's clock.
public struct AudioParam: AudioObject {
  public init(borrowing reference: JS) { self.reference = reference }

  public let reference: JS
  init(_ reference: JS) { self.reference = reference }
  public var value: Double {
    get { reference["value"].value }
    nonmutating set { reference["value"] = .num(newValue) }
  }
  public func setValueAtTime(_ value: Double, at time: Double) {
    reference.call("setValueAtTime", .num(value), .num(time))
  }
  public func linearRampToValueAtTime(_ value: Double, at time: Double) {
    reference.call("linearRampToValueAtTime", .num(value), .num(time))
  }
  public func exponentialRampToValueAtTime(_ value: Double, at time: Double) {
    reference.call("exponentialRampToValueAtTime", .num(value), .num(time))
  }
  public func setTargetAtTime(_ value: Double, at time: Double, timeConstant: Double) {
    reference.call("setTargetAtTime", .num(value), .num(time), .num(timeConstant))
  }
  public func cancelScheduledValues(from time: Double) {
    reference.call("cancelScheduledValues", .num(time))
  }
}

public protocol AudioNode: AudioObject {
}
extension AudioNode {
  @discardableResult
  public func connect<T: AudioNode>(_ destination: T) -> T {
    reference.call("connect", destination.reference)
    return destination
  }
  public func disconnect() { reference.call("disconnect") }
}
public protocol ScheduledSource: AudioNode {}
extension ScheduledSource {
  public func start(at time: Double) { reference.call("start", .num(time)) }
  public func stop(at time: Double) { reference.call("stop", .num(time)) }
}

public struct DestinationNode: AudioNode {
  public init(borrowing reference: JS) { self.reference = reference }
  public let reference: JS
}
public struct GainNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public var gain: AudioParam { AudioParam(reference["gain"]) }
}
public struct StereoPannerNode: AudioNode {
  public init(borrowing reference: JS) { self.reference = reference }

  public let reference: JS
  public var pan: AudioParam { AudioParam(reference["pan"]) }
}
public struct OscillatorNode: ScheduledSource {
  public init(borrowing reference: JS) { self.reference = reference }

  public enum Waveform { case sine, triangle, sawtooth, square }
  public let reference: JS
  public var frequency: AudioParam { AudioParam(reference["frequency"]) }
  public func setWaveform(_ waveform: Waveform) {
    switch waveform {
    case .sine: reference["type"] = .text("sine")
    case .triangle: reference["type"] = .text("triangle")
    case .sawtooth: reference["type"] = .text("sawtooth")
    case .square: reference["type"] = .text("square")
    }
  }
}
public struct BiquadFilterNode: AudioNode {
  public init(borrowing reference: JS) { self.reference = reference }

  public enum Filter: String, CaseIterable {
    case highpass, lowpass, bandpass, lowshelf, highshelf, peaking, notch, allpass
  }
  public let reference: JS
  public var frequency: AudioParam { AudioParam(reference["frequency"]) }
  public var gain: AudioParam { AudioParam(reference["gain"]) }
  public var q: AudioParam { AudioParam(reference["Q"]) }
  public func setFilter(_ type: Filter) {
    reference["type"] = .string(type.rawValue)
  }
}
public struct WaveShaperNode: AudioNode {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public func setCurve(_ values: [Float]) { reference["curve"] = floatArray(values) }
}
public struct AudioBuffer: AudioObject {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public func copyToChannel(_ values: [Float], channel: Int) {
    reference.call("copyToChannel", floatArray(values), .num(Double(channel)))
  }
}
public struct BufferSourceNode: ScheduledSource {
  public init(borrowing reference: JS) { self.reference = reference }

  public let reference: JS
  public func setBuffer(_ buffer: AudioBuffer, loop: Bool = false) {
    reference["buffer"] = buffer.reference
    reference["loop"] = .bool(loop)
  }
}

public struct AudioContext: BaseAudioContext {
  public let reference: JS
  public init() { reference = JS.new("AudioContext") }
  public init(borrowing reference: JS) { self.reference = reference }
  public func resume() -> JS { reference.call("resume") }
  public func suspend() -> JS { reference.call("suspend") }
  public func close() -> JS { reference.call("close") }
}

extension BaseAudioContext {
  public var destination: DestinationNode { DestinationNode(borrowing: reference["destination"]) }
  public var currentTime: Double { reference["currentTime"].value }
  public var sampleRate: Double { reference["sampleRate"].value }
  public var running: Bool { reference["state"].matches("running") }
  public func createGain() -> GainNode { GainNode(borrowing: reference.call("createGain")) }
  public func createOscillator() -> OscillatorNode {
    OscillatorNode(borrowing: reference.call("createOscillator"))
  }
  public func createStereoPanner() -> StereoPannerNode {
    StereoPannerNode(borrowing: reference.call("createStereoPanner"))
  }
  public func createWaveShaper() -> WaveShaperNode {
    WaveShaperNode(borrowing: reference.call("createWaveShaper"))
  }
  public func createBiquadFilter() -> BiquadFilterNode {
    BiquadFilterNode(borrowing: reference.call("createBiquadFilter"))
  }
  public func createBufferSource() -> BufferSourceNode {
    BufferSourceNode(borrowing: reference.call("createBufferSource"))
  }
  public func createBuffer(channels: Int, length: Int, sampleRate: Double) -> AudioBuffer {
    AudioBuffer(
      borrowing: reference.call(
        "createBuffer", .num(Double(channels)), .num(Double(length)), .num(sampleRate)))
  }
}
