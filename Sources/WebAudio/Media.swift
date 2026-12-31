import WebBindings

extension AudioContext {
  public func createMediaElementSource(_ element: JS) -> MediaElementAudioSourceNode {
    .init(borrowing: reference.call("createMediaElementSource", element))
  }
  public func createMediaStreamSource(_ stream: JS) -> MediaStreamAudioSourceNode {
    .init(borrowing: reference.call("createMediaStreamSource", stream))
  }
  public func createMediaStreamTrackSource(_ track: JS) -> MediaStreamTrackAudioSourceNode? {
    guard reference["createMediaStreamTrackSource"].present else { return nil }
    return .init(borrowing: reference.call("createMediaStreamTrackSource", track))
  }
  public func createMediaStreamDestination() -> MediaStreamAudioDestinationNode {
    .init(borrowing: reference.call("createMediaStreamDestination"))
  }
}
extension MediaStreamAudioDestinationNode {
  public var stream: JS { reference["stream"] }
}
extension AudioWorklet {
  public func addModule(_ url: String) -> JS { reference.call("addModule", .string(url)) }
}
extension BaseAudioContext {
  public func createWorkletNode(_ name: String, options: JS = .none) -> AudioWorkletNode {
    .init(
      borrowing: JS.global["Reflect"].call(
        "construct", JS.global["AudioWorkletNode"], arguments(reference, .string(name), options)))
  }
}
private func arguments(_ a: JS, _ b: JS, _ options: JS) -> JS {
  let list = JS.list()
  list.call("push", a, b, options)
  return list
}
extension AudioWorkletNode {
  public var port: JS { reference["port"] }
  public func parameter(_ name: String) -> AudioParam? {
    let param = reference["parameters"].call("get", .string(name))
    return param.present ? AudioParam(borrowing: param) : nil
  }
  public func onProcessorError(_ callback: JS) { reference["onprocessorerror"] = callback }
}
