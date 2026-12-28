import Foundation

/// A time on a day, as the wall shows them. Not an instant: 14:00 stays 14:00 when the phone changes
/// time zone or the clocks change (docs/features/F05-weekly-meal-prep-calendar.md, Data).
public struct WallClockTime: Hashable, Comparable, Sendable {
  public var day: Day
  public var time: TimeOfDay

  public init(day: Day, time: TimeOfDay) {
    self.day = day
    self.time = time
  }

  /// What the wall shows at `instant` in `zone`. Only "now" may start from an instant.
  public init(_ instant: Date, in zone: TimeZone) {
    let local = instant.timeIntervalSinceReferenceDate + Double(zone.secondsFromGMT(for: instant))
    let minutes = Int((local / 60).rounded(.down))
    let day = Int((local / 86_400).rounded(.down))
    let time = minutes - day * TimeOfDay.minutesPerDay
    self.init(day: Day(number: day), time: TimeOfDay(hour: time / 60, minute: time % 60))
  }

  /// This time as if the wall were in GMT, where no hour is skipped or repeated. For pickers and
  /// formats, which must also use GMT; it says nothing about when this time happens.
  public var pickerDate: Date { day.pickerDate.addingTimeInterval(Double(time.minutes) * 60) }

  public init(pickerDate: Date) {
    self.init(pickerDate, in: .gmt)
  }

  /// Moves the hands of the clock, past midnight if needed, whatever the clocks do that night.
  public func adding(minutes: Int) -> WallClockTime {
    WallClockTime(pickerDate: pickerDate.addingTimeInterval(Double(minutes) * 60))
  }

  public static func < (left: WallClockTime, right: WallClockTime) -> Bool {
    (left.day, left.time) < (right.day, right.time)
  }
}
