// Deliberately import only the consumer-facing API, without host SPI.
import WebAudio

@MainActor
func renderPulse(rate: Double, amplitude: Double) async throws -> Bool {
  let context = try OfflineAudioContext(channels: 1, length: 2048, sampleRate: rate)
  let source = try context.createConstantSource()
  let gain = try context.createGain()
  try source.connect(gain).connect(context.destination)
  let envelope = try AudioEnvelope(
    initial: 0,
    segments: [
      .linear(to: amplitude, seconds: 256 / rate),
      .hold(seconds: 512 / rate),
      .linear(to: 0, seconds: 256 / rate),
    ])
  let end = try envelope.schedule(on: gain.gain, at: 0)
  try source.start()
  try source.stop(at: end)
  let rendered = try await context.startRendering()
  let samples = try rendered.read(channel: 0)
  return rendered.sampleRate == rate && samples.count == 2048
    && abs(Double(samples[400]) - amplitude) < 0.0001
    && samples[1200...].allSatisfy { $0 == 0 }
}

@MainActor
func checkContextBoundary() throws -> Bool {
  let first = try OfflineAudioContext(channels: 1, length: 128, sampleRate: 48000)
  let second = try OfflineAudioContext(channels: 1, length: 128, sampleRate: 48000)
  let node = try first.createGain()
  do {
    try node.connect(second.destination)
    return false
  } catch AudioError.browser(name: "InvalidAccessError", message: _) {
    try node.connect(first.destination)
    try node.disconnect()
    return true
  }
}
