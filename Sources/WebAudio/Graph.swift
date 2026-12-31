import WebBindings

public protocol AudioObject {
  var reference: JS { get }
  init(borrowing reference: JS)
}

public struct AudioHandle<Value: AudioObject> {
  private let storage: JSHandle
  fileprivate init(_ value: Value) { storage = JSHandle(value.reference) }
  public func borrow() -> Value { Value(borrowing: storage.borrow()) }
}

extension AudioObject {
  public func retain() -> AudioHandle<Self> { AudioHandle(self) }
}

public enum AudioState: String, CaseIterable {
  case suspended, running, closed, interrupted, unknown
}
public enum ChannelMode: String {
  case max
  case clampedMax = "clamped-max"
  case explicit
}
public enum ChannelInterpretation: String { case speakers, discrete }
public enum AutomationRate: String {
  case audio = "a-rate"
  case control = "k-rate"
}
public enum AudioError: Error, Equatable {
  case invalidFormat, invalidRange, invalidCurve, invalidCoefficients, invalidTime
}

public protocol BaseAudioContext: AudioObject {}
extension BaseAudioContext {
  public var state: AudioState {
    AudioState.allCases.first { reference["state"].same(.string($0.rawValue)) } ?? .unknown
  }
  public func decodeAudioData(_ arrayBuffer: JS) -> JS {
    reference.call("decodeAudioData", arrayBuffer)
  }
  public var audioWorklet: AudioWorklet? {
    let value = reference["audioWorklet"]
    return value.present ? AudioWorklet(borrowing: value) : nil
  }
  public var listener: AudioListener { AudioListener(borrowing: reference["listener"]) }
}

extension AudioContext {
  public enum Latency: String { case interactive, balanced, playback }
  public init(latency: Latency, sampleRate: Double? = nil) {
    let options = JS.record()
    options["latencyHint"] = .string(latency.rawValue)
    if let rate = sampleRate { options["sampleRate"] = .num(rate) }
    self.init(borrowing: .new("AudioContext", options))
  }
  public var baseLatency: Double { reference["baseLatency"].value }
  public var outputLatency: Double? {
    let value = reference["outputLatency"].value
    return value.isFinite ? value : nil
  }
  public func outputTimestamp() -> (contextTime: Double, performanceTime: Double)? {
    guard reference["getOutputTimestamp"].present else { return nil }
    let stamp = reference.call("getOutputTimestamp")
    return (stamp["contextTime"].value, stamp["performanceTime"].value)
  }
}

public struct OfflineAudioContext: BaseAudioContext {
  public let reference: JS
  public init(borrowing reference: JS) { self.reference = reference }
  public init(channels: Int, length: Int, sampleRate: Double) throws {
    guard channels > 0, length > 0, sampleRate.isFinite, sampleRate > 0 else {
      throw AudioError.invalidFormat
    }
    let options = JS.record()
    options["numberOfChannels"] = .num(Double(channels))
    options["length"] = .num(Double(length))
    options["sampleRate"] = .num(sampleRate)
    self.init(borrowing: .new("OfflineAudioContext", options))
  }
  public var length: Int { Int(reference["length"].value) }
  public func startRendering() -> JS { reference.call("startRendering") }
  public func suspend(at time: Double) -> JS { reference.call("suspend", .num(time)) }
  public func resume() -> JS { reference.call("resume") }
  public var supportsSuspension: Bool {
    reference["suspend"].present && reference["resume"].present
  }
}

extension AudioNode {
  public var numberOfInputs: Int { Int(reference["numberOfInputs"].value) }
  public var numberOfOutputs: Int { Int(reference["numberOfOutputs"].value) }
  public var channelCount: Int {
    get { Int(reference["channelCount"].value) }
    nonmutating set { reference["channelCount"] = .num(Double(newValue)) }
  }
  public func setChannelMode(_ mode: ChannelMode) {
    reference["channelCountMode"] = .string(mode.rawValue)
  }
  public func setChannelInterpretation(_ mode: ChannelInterpretation) {
    reference["channelInterpretation"] = .string(mode.rawValue)
  }
  @discardableResult
  public func connect<T: AudioNode>(_ node: T, output: Int, input: Int = 0) -> T {
    reference.call("connect", node.reference, .num(Double(output)), .num(Double(input)))
    return node
  }
  public func connect(_ parameter: AudioParam, output: Int = 0) {
    reference.call("connect", parameter.reference, .num(Double(output)))
  }
  public func disconnect(output: Int) { reference.call("disconnect", .num(Double(output))) }
  public func disconnect(_ node: some AudioNode, output: Int? = nil, input: Int? = nil) {
    if output != nil || input != nil {
      reference.call(
        "disconnect", node.reference, .num(Double(output ?? 0)),
        input.map { .num(Double($0)) } ?? .none)
    } else {
      reference.call("disconnect", node.reference)
    }
  }
  public func disconnect(_ parameter: AudioParam, output: Int? = nil) {
    reference.call("disconnect", parameter.reference, output.map { .num(Double($0)) } ?? .none)
  }
}
extension DestinationNode {
  public var maxChannelCount: Int { Int(reference["maxChannelCount"].value) }
}
extension ScheduledSource {
  public func onEnded(_ callback: JS) { reference["onended"] = callback }
}
extension AudioParam {
  public var defaultValue: Double { reference["defaultValue"].value }
  public var minValue: Double { reference["minValue"].value }
  public var maxValue: Double { reference["maxValue"].value }
  public func setAutomationRate(_ rate: AutomationRate) {
    reference["automationRate"] = .string(rate.rawValue)
  }
  public func setValueCurveAtTime(_ values: [Float], at time: Double, duration: Double) throws {
    guard values.count >= 2, values.allSatisfy({ $0.isFinite }) else {
      throw AudioError.invalidCurve
    }
    guard time.isFinite, time >= 0, duration.isFinite, duration > 0 else {
      throw AudioError.invalidTime
    }
    reference.call("setValueCurveAtTime", floatArray(values), .num(time), .num(duration))
  }
  /// Returns false when the engine lacks cancelAndHoldAtTime. Cancellation alone cannot emulate it.
  public func cancelAndHold(at time: Double) -> Bool {
    guard reference["cancelAndHoldAtTime"].present else { return false }
    reference.call("cancelAndHoldAtTime", .num(time))
    return true
  }
}
