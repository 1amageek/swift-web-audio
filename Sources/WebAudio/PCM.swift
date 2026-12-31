import JavaScriptKit

public final class AudioBuffer: AudioObject {
  public var length: Int { Int(number("length")) }
  public var numberOfChannels: Int { Int(number("numberOfChannels")) }
  public var sampleRate: Double { number("sampleRate") }
  public var duration: Double { number("duration") }
  private func validate(_ channel: Int, _ offset: Int, _ count: Int) throws {
    guard (0..<numberOfChannels).contains(channel), offset >= 0, offset <= length,
      count >= 0, count <= length - offset
    else { throw AudioError.invalidRange }
  }
  public func write(_ data: [Float], channel: Int, offset: Int = 0) throws {
    try validate(channel, offset, data.count)
    if !data.isEmpty {
      try call("copyToChannel", JSTypedArray<Float>(data), channel, offset)
    }
  }
  public func read(channel: Int, offset: Int = 0, count: Int? = nil) throws -> [Float] {
    try validate(channel, offset, 0)
    let size = count ?? (length - offset)
    try validate(channel, offset, size)
    if size == 0 { return [] }
    let view = JSTypedArray<Float>(length: size)
    try call("copyFromChannel", view, channel, offset)
    return view.withUnsafeBytes { Array($0) }
  }
}

public class FrequencyFilter: AudioNode {
  public func frequencyResponse(at frequencies: [Float]) throws -> (
    magnitude: [Float], phase: [Float]
  ) {
    let mag = JSTypedArray<Float>(length: frequencies.count)
    let phase = JSTypedArray<Float>(length: frequencies.count)
    try call("getFrequencyResponse", JSTypedArray<Float>(frequencies), mag, phase)
    return (mag.withUnsafeBytes { Array($0) }, phase.withUnsafeBytes { Array($0) })
  }
}
extension AnalyserNode {
  public var fftSize: Int { Int(number("fftSize")) }
  public var frequencyBinCount: Int { Int(number("frequencyBinCount")) }
  public func setFFTSize(_ size: Int) throws {
    guard (32...32768).contains(size), size.nonzeroBitCount == 1 else {
      throw AudioError.invalidRange
    }
    try set("fftSize", size)
  }
  public enum Domain { case time, frequency }
  public func samples(_ domain: Domain) throws -> [Float] {
    let view = JSTypedArray<Float>(length: domain == .time ? fftSize : frequencyBinCount)
    try call(domain == .time ? "getFloatTimeDomainData" : "getFloatFrequencyData", view)
    return view.withUnsafeBytes { Array($0) }
  }
  public func bytes(_ domain: Domain) throws -> [UInt8] {
    let view = JSTypedArray<UInt8>(length: domain == .time ? fftSize : frequencyBinCount)
    try call(domain == .time ? "getByteTimeDomainData" : "getByteFrequencyData", view)
    return view.withUnsafeBytes { Array($0) }
  }
}
