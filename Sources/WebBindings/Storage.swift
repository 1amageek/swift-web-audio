@_extern(wasm, module: "web", name: "retain")
private func retainValue(_ id: Int32) -> Int32
@_extern(wasm, module: "web", name: "borrow")
private func borrowValue(_ handle: Int32) -> Int32
@_extern(wasm, module: "web", name: "release")
private func releaseValue(_ handle: Int32)
@_extern(wasm, module: "web", name: "text")
private func utf8(_ address: UnsafePointer<UInt8>, _ count: Int32) -> Int32
@_extern(wasm, module: "web", name: "copy")
private func copyBytes(_ id: Int32, _ address: UnsafeMutableRawPointer, _ count: Int32)

/// An owned host reference. Only borrow inside a call on the original reactor.
public final class JSHandle {
  private let key: Int32
  public init(_ value: JS) { key = retainValue(value.id) }
  deinit { releaseValue(key) }
  public func borrow() -> JS { JS(id: borrowValue(key)) }
}

extension JS {
  public static func string(_ value: String) -> JS {
    var value = value
    return value.withUTF8 { bytes in
      guard let base = bytes.baseAddress else { return .text("") }
      return JS(id: utf8(base, Int32(bytes.count)))
    }
  }

  /// Copies the complete view. The host checks the exact byte count before writing.
  public func copyBytesTo(_ buffer: UnsafeMutableRawBufferPointer) {
    if let address = buffer.baseAddress { copyBytes(id, address, Int32(buffer.count)) }
  }
}
