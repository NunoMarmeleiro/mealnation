import CoreGraphics

/// The days the calendar can show, as columns numbered from 0.
public struct CalendarDays: Equatable, Sendable {
  /// How many columns are on screen.
  public static let visible = 3

  public let all: ClosedRange<Day>

  /// A year back and two ahead: far beyond what anyone plans, and still a short scroll view.
  public init(around today: Day) {
    all = today.adding(days: -365)...today.adding(days: 730)
  }

  public var count: Int { index(of: all.upperBound) + 1 }

  public func index(of day: Day) -> Int { all.lowerBound.days(until: day) }

  public func day(at index: Int) -> Day { all.lowerBound.adding(days: index) }

  /// `day`, or the nearest one that can be the first on screen with every column filled.
  public func leading(_ day: Day) -> Day {
    min(max(day, all.lowerBound), all.upperBound.adding(days: 1 - Self.visible))
  }

  /// The column that a swipe ends on: the next or previous one, however hard the flick.
  public func index(
    swipingFrom start: CGFloat, to end: CGFloat, columnWidth: CGFloat
  ) -> Int {
    let first = Int((start / columnWidth).rounded())
    let columns = (end - start) / columnWidth
    let step = abs(columns) < 0.2 ? 0 : columns > 0 ? 1 : -1
    return min(max(first + step, 0), count - Self.visible)
  }
}
