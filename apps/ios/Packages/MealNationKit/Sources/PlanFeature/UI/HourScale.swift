import CoreGraphics

/// Turns minutes into heights on the hour grid and back. Every hour has the same height, also on a
/// day when the clocks change.
public struct HourScale: Equatable, Sendable {
  public let hourHeight: CGFloat

  public init(hourHeight: CGFloat) {
    self.hourHeight = hourHeight
  }

  public var height: CGFloat { y(ofMinute: TimeOfDay.minutesPerDay) }

  public func y(ofMinute minute: Int) -> CGFloat { CGFloat(minute) * hourHeight / 60 }

  /// The quarter of an hour nearest to a tap.
  public func time(atY y: CGFloat) -> TimeOfDay {
    let quarter = min(max(Int((y / hourHeight * 4).rounded()), 0), 24 * 4 - 1)
    return TimeOfDay(hour: quarter / 4, minute: quarter % 4 * 15)
  }
}
