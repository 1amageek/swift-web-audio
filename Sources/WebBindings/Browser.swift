// Only trusted, precompiled Swift links these imports. Both property names
// and methods are StaticString literals, never supplied by a score.
@_extern(wasm, module: "web", name: "literal")
private func literal(_ ptr: UnsafePointer<UInt8>, _ count: Int32) -> Int32
@_extern(wasm, module: "web", name: "number")
private func number(_ value: Double) -> Int32
@_extern(wasm, module: "web", name: "boolean")
private func boolean(_ value: Int32) -> Int32
@_extern(wasm, module: "web", name: "object")
private func object() -> Int32
@_extern(wasm, module: "web", name: "array")
private func array() -> Int32
@_extern(wasm, module: "web", name: "truth")
private func truth(_ id: Int32) -> Int32
@_extern(wasm, module: "web", name: "double")
private func double(_ id: Int32) -> Double
@_extern(wasm, module: "web", name: "equal")
private func equal(_ lhs: Int32, _ rhs: Int32) -> Int32
@_extern(wasm, module: "web", name: "get")
private func read(_ id: Int32, _ key: Int32) -> Int32
@_extern(wasm, module: "web", name: "set")
private func write(_ id: Int32, _ key: Int32, _ value: Int32)
@_extern(wasm, module: "web", name: "construct")
private func construct(_ name: Int32, _ options: Int32) -> Int32
@_extern(wasm, module: "web", name: "call")
private func callMethod(_ id: Int32, _ key: Int32, _ a: Int32, _ b: Int32, _ c: Int32) -> Int32

/// A borrowed JavaScript value. Valid only during the current host.run call.
/// Keep durable browser objects in a host-owned record and reborrow each time.
public struct JS {
  public init(id: Int32) { self.id = id }
  public let id: Int32
  public static var global: JS { JS(id: 1) }
  public static var none: JS { JS(id: 0) }
  public static func argument(_ index: Int32) -> JS { JS(id: index + 2) }
  public static func text(_ value: StaticString) -> JS {
    JS(id: literal(value.utf8Start, Int32(value.utf8CodeUnitCount)))
  }
  public static func num(_ value: Double) -> JS { JS(id: number(value)) }
  public static func bool(_ value: Bool) -> JS { JS(id: boolean(value ? 1 : 0)) }
  public static func record() -> JS { JS(id: object()) }
  public static func list() -> JS { JS(id: array()) }
  public static func new(_ name: StaticString, _ options: JS = .none) -> JS {
    JS(id: construct(text(name).id, options.id))
  }
  public var present: Bool { truth(id) != 0 }
  public var value: Double { double(id) }
  public func matches(_ name: StaticString) -> Bool { equal(id, JS.text(name).id) != 0 }
  public subscript(key: StaticString) -> JS {
    get { JS(id: read(id, JS.text(key).id)) }
    nonmutating set { write(id, JS.text(key).id, newValue.id) }
  }
  @discardableResult
  public func call(_ method: StaticString, _ a: JS = .none, _ b: JS = .none, _ c: JS = .none) -> JS
  {
    JS(id: callMethod(id, JS.text(method).id, a.id, b.id, c.id))
  }
}

@_extern(wasm, module: "web", name: "string")
private func isString(_ id: Int32) -> Int32

extension JS {
  public func same(_ other: JS) -> Bool { equal(id, other.id) != 0 }
  public var string: Bool { isString(id) != 0 }
  public func test(_ pattern: StaticString) -> Bool {
    string && JS.new("RegExp", .text(pattern)).call("test", self).present
  }
}
