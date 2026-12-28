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

  /// `column`, or the nearest one that can be the first on screen with every column filled.
  public func firstColumn(nearest column: Int) -> Int {
    min(max(column, 0), count - Self.visible)
  }

  /// `day`, or the nearest one that can be the first on screen with every column filled.
  public func leading(_ day: Day) -> Day {
    self.day(at: firstColumn(nearest: index(of: day)))
  }
}
