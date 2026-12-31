import WebBindings

extension AudioBuffer {
  public var length: Int { Int(reference["length"].value) }
  public var numberOfChannels: Int { Int(reference["numberOfChannels"].value) }
  public var sampleRate: Double { reference["sampleRate"].value }
  public var duration: Double { reference["duration"].value }
  private func validate(_ channel: Int, _ offset: Int, _ count: Int) throws {
    guard (0..<numberOfChannels).contains(channel), offset >= 0, offset <= length,
      count >= 0, count <= length - offset
    else { throw AudioError.invalidRange }
  }
  public func write(_ data: [Float], channel: Int, offset: Int = 0) throws {
    try validate(channel, offset, data.count)
    if !data.isEmpty {
      reference.call("copyToChannel", floatArray(data), .num(Double(channel)), .num(Double(offset)))
    }
  }
  public func read(channel: Int, offset: Int = 0, count: Int? = nil) throws -> [Float] {
    try validate(channel, offset, 0)
    let size = count ?? (length - offset)
    try validate(channel, offset, size)
    if size == 0 { return [] }
    let view = JS.new("Float32Array", .num(Double(size)))
    reference.call("copyFromChannel", view, .num(Double(channel)), .num(Double(offset)))
    return view.samples(count: size)
  }
}

extension BufferSourceNode {
  public func start(at time: Double, offset: Double, duration: Double? = nil) {
    reference.call("start", .num(time), .num(offset), duration.map(JS.num) ?? .none)
  }
  public var loop: Bool {
    get { reference["loop"].present }
    nonmutating set { reference["loop"] = .bool(newValue) }
  }
}

extension JS {
  fileprivate func samples(count: Int) -> [Float] {
    var result = [Float](repeating: 0, count: count)
    result.withUnsafeMutableBytes { copyBytesTo($0) }
    return result
  }
}
public protocol FrequencyFilter: AudioNode {}
extension BiquadFilterNode: FrequencyFilter {}
extension IIRFilterNode: FrequencyFilter {}
extension FrequencyFilter {
  public func frequencyResponse(at frequencies: [Float]) -> (magnitude: [Float], phase: [Float]) {
    let size = frequencies.count
    let mag = JS.new("Float32Array", .num(Double(size)))
    let phase = JS.new("Float32Array", .num(Double(size)))
    reference.call("getFrequencyResponse", floatArray(frequencies), mag, phase)
    return (mag.samples(count: size), phase.samples(count: size))
  }
}
extension AnalyserNode {
  public var fftSize: Int { Int(reference["fftSize"].value) }
  public var frequencyBinCount: Int { Int(reference["frequencyBinCount"].value) }
  public func setFFTSize(_ size: Int) throws {
    guard (32...32768).contains(size), size.nonzeroBitCount == 1 else {
      throw AudioError.invalidRange
    }
    reference["fftSize"] = .num(Double(size))
  }
  public enum Domain { case time, frequency }
  public func samples(_ domain: Domain) -> [Float] {
    let length = domain == .time ? fftSize : frequencyBinCount
    let view = JS.new("Float32Array", .num(Double(length)))
    reference.call(domain == .time ? "getFloatTimeDomainData" : "getFloatFrequencyData", view)
    return view.samples(count: length)
  }
  public func bytes(_ domain: Domain) -> [UInt8] {
    let length = domain == .time ? fftSize : frequencyBinCount
    let view = JS.new("Uint8Array", .num(Double(length)))
    reference.call(domain == .time ? "getByteTimeDomainData" : "getByteFrequencyData", view)
    var result = [UInt8](repeating: 0, count: length)
    result.withUnsafeMutableBytes { view.copyBytesTo($0) }
    return result
  }
}
