import JavaScriptKit

public enum ChannelMode: String {
  case max
  case clampedMax = "clamped-max"
  case explicit
}
public enum ChannelInterpretation: String { case speakers, discrete }
public class AudioNode: AudioObject {
  public var numberOfInputs: Int { Int(number("numberOfInputs")) }
  public var numberOfOutputs: Int { Int(number("numberOfOutputs")) }
  public var channelCount: Int { Int(number("channelCount")) }
  public func setChannelCount(_ count: Int) throws { try set("channelCount", count) }
  public func setChannelMode(_ mode: ChannelMode) throws {
    try set("channelCountMode", mode.rawValue)
  }
  public func setChannelInterpretation(_ mode: ChannelInterpretation) throws {
    try set("channelInterpretation", mode.rawValue)
  }

  @discardableResult
  public func connect<T: AudioNode>(_ destination: T, output: Int = 0, input: Int = 0) throws -> T {
    try call("connect", destination.reference, output, input)
    return destination
  }
  public func connect(_ param: AudioParam, output: Int = 0) throws {
    try call("connect", param.reference, output)
  }
  public func disconnect() throws { try call("disconnect") }
  public func disconnect(output: Int) throws { try call("disconnect", output) }
  public func disconnect(_ node: AudioNode, output: Int? = nil, input: Int? = nil) throws {
    if let input {
      try call("disconnect", node.reference, output ?? 0, input)
    } else if let output {
      try call("disconnect", node.reference, output)
    } else {
      try call("disconnect", node.reference)
    }
  }
  public func disconnect(_ param: AudioParam, output: Int? = nil) throws {
    if let output {
      try call("disconnect", param.reference, output)
    } else {
      try call("disconnect", param.reference)
    }
  }
}
public class ScheduledSource: AudioNode {
  public func start(at time: Double = 0) throws { try call("start", time) }
  public func stop(at time: Double = 0) throws { try call("stop", time) }
  public func onEnded(_ callback: @escaping () -> Void) throws {
    try listen("onended", once: true) { _ in callback() }
  }
  public func cancelOnEnded() throws { try listen("onended", nil) }
}
public final class DestinationNode: AudioNode {
  public var maxChannelCount: Int { Int(number("maxChannelCount")) }
}
public final class GainNode: AudioNode { public var gain: AudioParam { param("gain") } }
public final class StereoPannerNode: AudioNode { public var pan: AudioParam { param("pan") } }
public final class OscillatorNode: ScheduledSource {
  public enum Waveform: String { case sine, triangle, sawtooth, square }
  public var frequency: AudioParam { param("frequency") }
  public func setWaveform(_ waveform: Waveform) throws { try set("type", waveform.rawValue) }
  public func setPeriodicWave(_ wave: PeriodicWave) throws {
    try call("setPeriodicWave", wave.reference)
  }
}
public final class BiquadFilterNode: FrequencyFilter {
  public enum Filter: String, CaseIterable {
    case highpass, lowpass, bandpass, lowshelf, highshelf, peaking, notch, allpass
  }
  public var frequency: AudioParam { param("frequency") }
  public var gain: AudioParam { param("gain") }
  public var q: AudioParam { param("Q") }
  public func setFilter(_ type: Filter) throws { try set("type", type.rawValue) }
}
public final class WaveShaperNode: AudioNode {
  public enum Oversample: String {
    case none
    case twice = "2x"
    case fourTimes = "4x"
  }
  public func setOversample(_ mode: Oversample) throws { try set("oversample", mode.rawValue) }
  public func setCurve(_ values: [Float]) throws { try set("curve", JSTypedArray<Float>(values)) }
  public func clearCurve() throws { try set("curve", JSValue.null) }
}
public final class BufferSourceNode: ScheduledSource {
  public func setBuffer(_ buffer: AudioBuffer, loop: Bool = false) throws {
    try set("buffer", buffer.reference)
    try setLoop(loop)
  }
  public var loop: Bool { reference.loop.boolean == true }
  public func setLoop(_ loop: Bool) throws { try set("loop", loop) }
  public func start(at time: Double, offset: Double, duration: Double? = nil) throws {
    if let duration {
      try call("start", time, offset, duration)
    } else {
      try call("start", time, offset)
    }
  }
}
