import JavaScriptKit

public final class MediaElement: AudioObject {
  public convenience init(url: String) throws { self.init(try Self.construct("Audio", url)) }
}
public final class MediaStream: AudioObject {
  public func audioTracks() throws -> [MediaStreamTrack] {
    let tracks = try call("getAudioTracks").object!
    return (0..<Int(tracks.length.number!)).map { MediaStreamTrack(tracks[$0].object!) }
  }
}
public final class MediaStreamTrack: AudioObject {
  public func stop() throws { try call("stop") }
}
extension AudioContext {
  public func createMediaElementSource(_ element: MediaElement) throws
    -> MediaElementAudioSourceNode
  {
    try .init(call("createMediaElementSource", element.reference).object!)
  }
  public func createMediaStreamSource(_ stream: MediaStream) throws -> MediaStreamAudioSourceNode {
    try .init(call("createMediaStreamSource", stream.reference).object!)
  }
  public func createMediaStreamTrackSource(_ track: MediaStreamTrack) throws
    -> MediaStreamTrackAudioSourceNode?
  {
    guard reference.createMediaStreamTrackSource.object != nil else { return nil }
    return try .init(call("createMediaStreamTrackSource", track.reference).object!)
  }
  public func createMediaStreamDestination() throws -> MediaStreamAudioDestinationNode {
    try .init(call("createMediaStreamDestination").object!)
  }
}
extension MediaStreamAudioDestinationNode {
  public var stream: MediaStream { MediaStream(reference.stream.object!) }
}
extension AudioWorklet {
  public func addModule(_ url: String) async throws { try await resolve(call("addModule", url)) }
}
extension BaseAudioContext {
  public func createWorkletNode(
    _ name: String, inputs: Int = 1, outputs: Int = 1, parameters: [String: Double] = [:]
  ) throws -> AudioWorkletNode {
    let options = JSObject()
    options.numberOfInputs = inputs.jsValue
    options.numberOfOutputs = outputs.jsValue
    let values = JSObject()
    for (key, value) in parameters { values[key] = value.jsValue }
    options.parameterData = values.jsValue
    return try AudioWorkletNode(Self.construct("AudioWorkletNode", reference, name, options))
  }
}
public final class AudioMessagePort: AudioObject {
  public func post(_ message: String) throws { try call("postMessage", message) }
  public func close() throws { try call("close") }
}
extension AudioWorkletNode {
  public var port: AudioMessagePort { AudioMessagePort(reference.port.object!) }
  public func parameter(_ name: String) throws -> AudioParam? {
    try AudioObject(reference.parameters.object!).call("get", name).object.map(AudioParam.init)
  }
  public func onProcessorError(_ callback: @escaping () -> Void) throws {
    try set(
      "onprocessorerror",
      JSClosure { _ in
        callback()
        return .undefined
      })
  }
}
