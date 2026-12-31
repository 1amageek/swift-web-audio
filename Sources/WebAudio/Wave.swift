/// Uncompressed RIFF/WAVE export for mono or stereo buffers. No Foundation dependency.
extension AudioBuffer {
  public func wavePCM16() throws -> [UInt8] {
    let channels = numberOfChannels
    let frames = length
    let strideBytes = channels * 2
    guard (1...2).contains(channels), frames > 0, frames <= (Int.max - 44) / strideBytes,
      let rate = UInt32(exactly: sampleRate), rate > 0, rate <= UInt32.max / UInt32(strideBytes)
    else { throw AudioError.invalidFormat }
    let size = frames * strideBytes
    var bytes = [UInt8](repeating: 0, count: 44 + size)
    func write<T: FixedWidthInteger>(_ field: T, at offset: Int) {
      withUnsafeBytes(of: field.littleEndian) {
        bytes.replaceSubrange(offset..<(offset + $0.count), with: $0)
      }
    }
    write(UInt32(0x4646_4952), at: 0)  // RIFF
    write(UInt32(36 + size), at: 4)
    write(UInt32(0x4556_4157), at: 8)  // WAVE
    write(UInt32(0x2074_6d66), at: 12)  // fmt
    write(UInt32(16), at: 16)
    write(UInt16(1), at: 20)
    write(UInt16(channels), at: 22)
    write(rate, at: 24)
    write(rate * UInt32(strideBytes), at: 28)
    write(UInt16(strideBytes), at: 32)
    write(UInt16(16), at: 34)
    write(UInt32(0x6174_6164), at: 36)  // data
    write(UInt32(size), at: 40)
    for channel in 0..<channels {
      let samples = try read(channel: channel)
      var position = 44 + 2 * channel
      for sample in samples {
        let normalized = sample.isFinite ? min(1, max(-1, sample)) : 0
        let value = Int16(clamping: Int((normalized * 32768).rounded()))
        bytes[position] = UInt8(truncatingIfNeeded: value)
        bytes[position + 1] = UInt8(truncatingIfNeeded: value >> 8)
        position += strideBytes
      }
    }
    return bytes
  }
}
