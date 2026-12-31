import JavaScriptKit

public final class MediaElement: AudioObject {
  public var currentTime: Double { number("currentTime") }
  public var duration: Double { number("duration") }
  public var paused: Bool { reference.paused.boolean == true }
  public var playbackRate: Double { number("playbackRate") }
  public func load() throws { try call("load") }
  public func play() async throws { try await resolve(call("play")) }
  public func pause() throws { try call("pause") }
  public func seek(to time: Double) throws {
    guard time.isFinite, time >= 0 else { throw AudioError.invalidTime }
    try set("currentTime", time)
  }
  public func setPlaybackRate(_ rate: Double) throws {
    guard rate.isFinite else { throw AudioError.invalidRange }
    try set("playbackRate", rate)
  }
  public func onEnded(_ callback: @escaping () -> Void) throws {
    try listen("onended", once: true) { _ in callback() }
  }
  public func cancelOnEnded() throws { try listen("onended", nil) }
  public convenience init(url: String) throws { self.init(try Self.construct("Audio", url)) }
}
public final class MediaStream: AudioObject {
  public func audioTracks() throws -> [MediaStreamTrack] {
    let tracks = try call("getAudioTracks").requireObject("getAudioTracks")
    guard let length = tracks.length.number, let count = Int(exactly: length), count >= 0 else {
      throw AudioError.invalidFormat
    }
    return try (0..<count).map {
      try MediaStreamTrack(tracks[$0].requireObject("MediaStreamTrack"))
    }
  }
}
public final class MediaStreamTrack: AudioObject {
  public func stop() throws { try call("stop") }
}
extension AudioContext {
  public func createMediaElementSource(_ element: MediaElement) throws
    -> MediaElementAudioSourceNode
  {
    try .init(
      call("createMediaElementSource", element.reference).requireObject("createMediaElementSource"))
  }
  public func createMediaStreamSource(_ stream: MediaStream) throws -> MediaStreamAudioSourceNode {
    try .init(
      call("createMediaStreamSource", stream.reference).requireObject("createMediaStreamSource"))
  }
  public func createMediaStreamTrackSource(_ track: MediaStreamTrack) throws
    -> MediaStreamTrackAudioSourceNode?
  {
    guard reference.createMediaStreamTrackSource.object != nil else { return nil }
    return try .init(
      call("createMediaStreamTrackSource", track.reference).requireObject(
        "createMediaStreamTrackSource"))
  }
  public func createMediaStreamDestination() throws -> MediaStreamAudioDestinationNode {
    try .init(call("createMediaStreamDestination").requireObject("createMediaStreamDestination"))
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
  public func onMessage(_ callback: @escaping (String) -> Void) throws {
    try listen("onmessage") { args in
      if let message = args.first?.object?.data.string { callback(message) }
    }
  }
  public func cancelOnMessage() throws { try listen("onmessage", nil) }
  public func close() throws {
    try cancelOnMessage()
    try call("close")
  }
}
extension AudioWorkletNode {
  public func parameter(_ name: String) throws -> AudioParam? {
    try AudioObject(reference.parameters.requireObject("parameters")).call("get", name).object.map(
      AudioParam.init)
  }
  public func onProcessorError(_ callback: @escaping () -> Void) throws {
    try listen("onprocessorerror", once: true) { _ in callback() }
  }
  public func cancelOnProcessorError() throws { try listen("onprocessorerror", nil) }
}
