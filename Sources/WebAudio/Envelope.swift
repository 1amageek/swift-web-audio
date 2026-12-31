/// Reusable automation expressed in seconds relative to a start time.
/// The complete shape and clock range are checked before the first browser call.
public struct AudioEnvelope: Sendable {
  public enum Segment: Sendable {
    case hold(seconds: Double)
    case linear(to: Double, seconds: Double)
    case exponential(to: Double, seconds: Double)
  }

  public let initial: Double
  public let segments: [Segment]
  public let duration: Double
  private let ends: [Double]

  public init(initial: Double, segments: [Segment]) throws {
    guard Float(initial).isFinite else { throw AudioError.invalidCurve }
    var offsets = [Double]()
    var elapsed = 0.0
    var level = initial
    for segment in segments {
      let seconds: Double
      switch segment {
      case .hold(let length): seconds = length
      case .linear(let target, let length):
        seconds = length
        level = target
      case .exponential(let target, let length):
        guard Float(level) != 0, Float(target) != 0, level.sign == target.sign else {
          throw AudioError.invalidCurve
        }
        seconds = length
        level = target
      }
      guard Float(level).isFinite else { throw AudioError.invalidCurve }
      let next = elapsed + seconds
      guard next.isFinite, next > elapsed else { throw AudioError.invalidTime }
      elapsed = next
      offsets.append(next)
    }
    self.initial = initial
    self.segments = segments
    self.duration = elapsed
    self.ends = offsets
  }

  /// Does not cancel existing events. Use an unoccupied interval on the parameter.
  @discardableResult
  @MainActor public func schedule(on parameter: AudioParam, at start: Double) throws -> Double {
    guard start.isFinite, start >= 0 else { throw AudioError.invalidTime }
    var previous = start
    for offset in ends {
      let end = start + offset
      guard end.isFinite, end > previous else { throw AudioError.invalidTime }
      previous = end
    }
    try parameter.setValueAtTime(initial, at: start)
    var level = initial
    for (segment, offset) in zip(segments, ends) {
      let end = start + offset
      switch segment {
      case .hold: try parameter.setValueAtTime(level, at: end)
      case .linear(let target, _):
        try parameter.linearRampToValueAtTime(target, at: end)
        level = target
      case .exponential(let target, _):
        try parameter.exponentialRampToValueAtTime(target, at: end)
        level = target
      }
    }
    return previous
  }
}
