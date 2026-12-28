import Foundation

/// A day as a paper calendar shows it, with no time zone, so it stays the same day wherever the
/// phone goes. Matches a SQL `date`.
public struct Day: Hashable, Comparable, Sendable {
  /// Days since 2001-01-01, Foundation's reference date.
  let number: Int

  init(number: Int) {
    self.number = number
  }

  /// Reads `yyyy-MM-dd`, the format of a SQL `date`. Nil for anything else.
  public init?(_ text: String) {
    guard let date = try? Date(text, strategy: Self.format) else { return nil }
    self = WallClockTime(date, in: .gmt).day
    // The parser takes "2026-3-9" and moves 30 February into March.
    guard self.text == text else { return nil }
  }

  /// The day as `yyyy-MM-dd`.
  public var text: String { pickerDate.formatted(Self.format) }

  public func adding(days: Int) -> Day { Day(number: number + days) }

  public func days(until other: Day) -> Int { other.number - number }

  public static func < (left: Day, right: Day) -> Bool { left.number < right.number }

  /// The day at midnight in GMT, for Foundation's formats and pickers, which must also use GMT.
  var pickerDate: Date { Date(timeIntervalSinceReferenceDate: Double(number) * 86_400) }

  private static let format = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
}
