import JavaScriptEventLoop
import JavaScriptKit

public enum AudioError: Error, Equatable {
  case invalidFormat, invalidRange, invalidCurve, invalidCoefficients, invalidTime
  case unsupported(String)
  case browser(name: String, message: String)

  init(_ exception: JSException) {
    let object = exception.thrownValue.object
    self = .browser(
      name: object?.name.string ?? "Error", message: object?.message.string ?? exception.description
    )
  }
}

/// JavaScriptKit owns this reference for the lifetime of its Swift wrapper.
/// Only host adapters need the explicit Interop SPI.
@MainActor public class AudioObject {
  @_spi(Interop) public let reference: JSObject
  @_spi(Interop) public init(_ reference: JSObject) { self.reference = reference }

  static func construct(_ name: String, _ arguments: ConvertibleToJSValue...) throws -> JSObject {
    guard let ctor = JSObject.global[name].object else { throw AudioError.unsupported(name) }
    do { return try ctor.throws.new(arguments: arguments) } catch let exception as JSException {
      throw AudioError(exception)
    }
  }

  @discardableResult
  func call(_ name: String, _ arguments: ConvertibleToJSValue...) throws -> JSValue {
    guard let function = reference[name].function else { throw AudioError.unsupported(name) }
    do { return try function.throws(this: reference, arguments: arguments) } catch let exception
      as JSException
    { throw AudioError(exception) }
  }

  func supports(_ key: String) -> Bool {
    JSObject.global.Reflect.object?.has?(reference, key).boolean == true
  }

  private final class Handler {
    var body: (([JSValue]) -> Void)?
  }
  private var handlers: [String: Handler] = [:]

  func listen(_ key: String, once: Bool = false, _ body: (([JSValue]) -> Void)?) throws {
    let handler = Handler()
    handler.body = body
    if body != nil {
      let closure = JSClosure { [weak self] args in
        let action = handler.body
        if once {
          handler.body = nil
          if let self, self.handlers[key] === handler { try? self.listen(key, nil) }
        }
        action?(args)
        return .undefined
      }
      do { try set(key, closure) } catch {
        handler.body = nil
        throw error
      }
    } else {
      try set(key, JSValue.null)
    }
    handlers.removeValue(forKey: key)?.body = nil
    if body != nil { handlers[key] = handler }
  }

  func set(_ key: String, _ value: ConvertibleToJSValue) throws {
    do {
      guard supports(key), let setter = JSObject.global.Reflect.object?.throwing.set,
        try setter(reference, key, value).boolean == true
      else {
        throw AudioError.unsupported(key)
      }
    } catch let exception as JSException { throw AudioError(exception) }
  }

  @discardableResult
  func resolve(_ result: JSValue) async throws -> JSValue {
    guard let promise = JSPromise.construct(from: result) else {
      throw AudioError.unsupported("Promise")
    }
    do { return try await promise.value(isolation: MainActor.shared) } catch {
      throw AudioError(error)
    }
  }

  func param(_ name: String) -> AudioParam { AudioParam(reference[name].object!) }
  func number(_ key: String) -> Double { reference[key].number ?? .nan }
}

/// Times are absolute seconds on the owning context's clock.
public final class AudioParam: AudioObject {
  public var value: Double { number("value") }
  public var minValue: Double { number("minValue") }
  public var maxValue: Double { number("maxValue") }
  public var defaultValue: Double { number("defaultValue") }
  public enum AutomationRate: String {
    case audio = "a-rate"
    case control = "k-rate"
  }
  public var supportsAutomationRate: Bool { supports("automationRate") }
  public func setAutomationRate(_ rate: AutomationRate) throws {
    try set("automationRate", rate.rawValue)
  }
  public func setValue(_ value: Double) throws { try set("value", value) }
  public func setValueAtTime(_ value: Double, at time: Double) throws {
    try call("setValueAtTime", value, time)
  }
  public func linearRampToValueAtTime(_ value: Double, at time: Double) throws {
    try call("linearRampToValueAtTime", value, time)
  }
  public func exponentialRampToValueAtTime(_ value: Double, at time: Double) throws {
    try call("exponentialRampToValueAtTime", value, time)
  }
  public func setTargetAtTime(_ value: Double, at time: Double, timeConstant: Double) throws {
    try call("setTargetAtTime", value, time, timeConstant)
  }
  public func cancelScheduledValues(from time: Double) throws {
    try call("cancelScheduledValues", time)
  }
  public func cancelAndHold(at time: Double) throws -> Bool {
    guard reference.cancelAndHoldAtTime.object != nil else { return false }
    try call("cancelAndHoldAtTime", time)
    return true
  }
  public func setValueCurveAtTime(_ values: [Float], at time: Double, duration: Double) throws {
    guard values.count >= 2, values.allSatisfy({ $0.isFinite }) else {
      throw AudioError.invalidCurve
    }
    guard time.isFinite, time >= 0, duration.isFinite, duration > 0 else {
      throw AudioError.invalidTime
    }
    try call("setValueCurveAtTime", JSTypedArray<Float>(values), time, duration)
  }
}

public class BaseAudioContext: AudioObject {
  public var currentTime: Double { number("currentTime") }
  public var sampleRate: Double { number("sampleRate") }
  public var destination: DestinationNode { DestinationNode(reference.destination.object!) }
  public var listener: AudioListener { AudioListener(reference.listener.object!) }
  public var state: AudioState { AudioState(rawValue: reference.state.string ?? "") ?? .unknown }
  public var running: Bool { state == .running }
  public var audioWorklet: AudioWorklet? { reference.audioWorklet.object.map(AudioWorklet.init) }

  public func decodeAudioData(_ bytes: [UInt8]) async throws -> AudioBuffer {
    let data = JSTypedArray<UInt8>(bytes)
    let buffer = try await resolve(call("decodeAudioData", data.jsObject.buffer))
    return try AudioBuffer(buffer.requireObject("AudioBuffer"))
  }
  public func createBuffer(channels: Int, length: Int, sampleRate: Double) throws -> AudioBuffer {
    guard channels > 0, length > 0, sampleRate.isFinite, sampleRate > 0 else {
      throw AudioError.invalidFormat
    }
    return try AudioBuffer(
      call("createBuffer", channels, length, sampleRate).requireObject("createBuffer"))
  }
}
public enum AudioState: String { case suspended, running, closed, interrupted, unknown }

public final class AudioContext: BaseAudioContext {
  public enum Latency: String { case interactive, balanced, playback }
  public convenience init(latency: Latency = .interactive, sampleRate: Double? = nil) throws {
    let options = JSObject()
    options.latencyHint = latency.rawValue.jsValue
    if let rate = sampleRate { options.sampleRate = rate.jsValue }
    self.init(try Self.construct("AudioContext", options))
  }
  public var baseLatency: Double? { reference.baseLatency.number }
  public var outputLatency: Double? { reference.outputLatency.number }
  public func outputTimestamp() throws -> (contextTime: Double, performanceTime: Double)? {
    guard reference.getOutputTimestamp.object != nil else { return nil }
    let stamp = try call("getOutputTimestamp").requireObject("getOutputTimestamp")
    guard let time = stamp.contextTime.number, let clock = stamp.performanceTime.number else {
      throw AudioError.unsupported("getOutputTimestamp")
    }
    return (time, clock)
  }
  public func resume() async throws { try await resolve(call("resume")) }
  public func suspend() async throws { try await resolve(call("suspend")) }
  public func close() async throws { try await resolve(call("close")) }
}

public final class OfflineAudioContext: BaseAudioContext {
  public convenience init(channels: Int, length: Int, sampleRate: Double) throws {
    guard channels > 0, length > 0, sampleRate.isFinite, sampleRate > 0 else {
      throw AudioError.invalidFormat
    }
    self.init(try Self.construct("OfflineAudioContext", channels, length, sampleRate))
  }
  public var length: Int { Int(number("length")) }
  public var supportsSuspension: Bool {
    reference.suspend.object != nil && reference.resume.object != nil
  }
  public func startRendering() async throws -> AudioBuffer {
    let buffer = try await resolve(call("startRendering"))
    return try AudioBuffer(buffer.requireObject("AudioBuffer"))
  }
  public func suspend(at time: Double) async throws { try await resolve(call("suspend", time)) }
  public func resume() async throws { try await resolve(call("resume")) }
}

extension JSValue {
  func requireObject(_ key: String) throws -> JSObject {
    guard let object else { throw AudioError.unsupported(key) }
    return object
  }
}
