/// A time as a wall clock shows it, to the minute, with no time zone. Matches a SQL `time`.
public struct TimeOfDay: Hashable, Comparable, Sendable {
  public static let minutesPerDay = 24 * 60

  /// Minutes since midnight, always less than a day.
  public let minutes: Int

  /// Nil outside the day.
  public init?(minutes: Int) {
    guard (0..<Self.minutesPerDay).contains(minutes) else { return nil }
    self.minutes = minutes
  }

  public init(hour: Int, minute: Int = 0) {
    precondition((0..<24).contains(hour) && (0..<60).contains(minute), "not a time of day")
    minutes = hour * 60 + minute
  }

  /// Reads `HH:mm`, with or without the seconds a SQL `time` adds. Nil for anything else.
  public init?(_ text: String) {
    guard let match = text.wholeMatch(of: /([01]\d|2[0-3]):([0-5]\d)(:[\d.]+)?/),
      let hour = Int(match.1), let minute = Int(match.2)
    else { return nil }
    self.init(hour: hour, minute: minute)
  }

  /// The time as `HH:mm`.
  public var text: String {
    [minutes / 60, minutes % 60].map { $0 < 10 ? "0\($0)" : "\($0)" }.joined(separator: ":")
  }

  public static func < (left: TimeOfDay, right: TimeOfDay) -> Bool { left.minutes < right.minutes }
}
