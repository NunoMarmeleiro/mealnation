import CoreGraphics

/// Turns columns into distances from the calendar's first day and back: the horizontal counterpart
/// of `HourScale`.
public struct ColumnScale: Equatable, Sendable {
  public let days: CalendarDays
  public let columnWidth: CGFloat

  public init(days: CalendarDays, columnWidth: CGFloat) {
    self.days = days
    self.columnWidth = columnWidth
  }

  public var width: CGFloat { x(ofColumn: days.count) }

  public func x(ofColumn column: Int) -> CGFloat { CGFloat(column) * columnWidth }

  /// The first column on screen when the calendar is scrolled to `x`.
  public func firstColumn(atX x: CGFloat) -> Int {
    days.firstColumn(nearest: Int((x / columnWidth).rounded()))
  }

  /// The column that a swipe ends on: the next or previous one, however hard the flick.
  public func firstColumn(swipingFrom start: CGFloat, to end: CGFloat) -> Int {
    let columns = (end - start) / columnWidth
    let step = abs(columns) < 0.2 ? 0 : columns > 0 ? 1 : -1
    return days.firstColumn(nearest: firstColumn(atX: start) + step)
  }
}
