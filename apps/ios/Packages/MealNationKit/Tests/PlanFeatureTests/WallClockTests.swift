import Foundation
import PlanFeature
import Testing

/// Days and times as the wall shows them: nothing here may depend on where the phone is.
@Suite struct WallClockTests {
  @Test func aDayReadsAndWritesTheDatabaseFormat() throws {
    let day = try #require(Day("2026-03-09"))
    #expect(day.text == "2026-03-09")
  }

  @Test(arguments: ["", "2026-3-9", "2026-02-30", "2026-13-01", "yesterday", "2026-03-09T00:00"])
  func whatIsNotADayIsRefused(text: String) {
    #expect(Day(text) == nil)
  }

  @Test(arguments: [
    ("2026-12-31", 1, "2027-01-01"),
    ("2028-02-28", 1, "2028-02-29"),
    ("2026-03-01", -1, "2026-02-28"),
    // Lisbon's clocks change on 2027-03-28 and 2026-10-25.
    ("2027-03-27", 2, "2027-03-29"),
    ("2026-10-24", 2, "2026-10-26"),
  ])
  func movesByWholeDays(from: String, days: Int, to: String) throws {
    let start = try #require(Day(from))
    let end = try #require(Day(to))
    #expect(start.adding(days: days) == end)
    #expect(start.days(until: end) == days)
  }

  @Test func aTimeReadsTheDatabaseFormat() {
    #expect(TimeOfDay("14:05:00") == TimeOfDay(hour: 14, minute: 5))
    #expect(TimeOfDay("00:00") == TimeOfDay(hour: 0, minute: 0))
    #expect(TimeOfDay(hour: 9, minute: 5).text == "09:05")
  }

  @Test(arguments: ["", "24:00:00", "12:60:00", "noon", "-1:00"])
  func whatIsNotATimeIsRefused(text: String) {
    #expect(TimeOfDay(text) == nil)
  }

  /// 2026-12-28 23:30 UTC is already the next day in Tokyo.
  @Test(arguments: [
    ("Europe/Lisbon", "2026-12-28", "23:30"),
    ("Asia/Tokyo", "2026-12-29", "08:30"),
    ("America/New_York", "2026-12-28", "18:30"),
  ])
  func nowIsWhatTheWallShowsWhereThePhoneIs(zone: String, day: String, time: String) throws {
    let instant = try Date("2026-12-28T23:30:00Z", strategy: .iso8601)
    let now = WallClockTime(instant, in: try #require(TimeZone(identifier: zone)))
    #expect(now.day.text == day)
    #expect(now.time.text == time)
  }

  /// In Lisbon, 01:00 to 02:00 is missing on 2027-03-28 and happens twice on 2026-10-25.
  @Test(arguments: [
    ("2027-03-28T00:59:00Z", "00:59"),
    ("2027-03-28T01:00:00Z", "02:00"),
    ("2026-10-25T00:30:00Z", "01:30"),
    ("2026-10-25T01:30:00Z", "01:30"),
  ])
  func nowFollowsTheClocksWhenTheyChange(instant: String, time: String) throws {
    let now = WallClockTime(
      try Date(instant, strategy: .iso8601),
      in: try #require(TimeZone(identifier: "Europe/Lisbon")))
    #expect(now.time.text == time)
  }

  /// The date picker works on a `Date`, so a chosen day and time must survive the trip, also at a
  /// time the clocks skip where the phone is.
  @Test(arguments: ["2027-03-28 01:30", "2026-10-25 01:30", "2026-12-28 00:00", "2026-07-01 23:59"])
  func aPickerGivesBackTheDayAndTimeItWasGiven(text: String) throws {
    let parts = text.split(separator: " ").map(String.init)
    let chosen = WallClockTime(
      day: try #require(Day(parts[0])), time: try #require(TimeOfDay(parts[1])))
    #expect(WallClockTime(pickerDate: chosen.pickerDate) == chosen)
  }

  @Test func comesInOrder() throws {
    let morning = WallClockTime(day: try #require(Day("2026-12-28")), time: TimeOfDay(hour: 8))
    let evening = WallClockTime(day: try #require(Day("2026-12-28")), time: TimeOfDay(hour: 20))
    let nextMorning = WallClockTime(day: try #require(Day("2026-12-29")), time: TimeOfDay(hour: 8))
    #expect([nextMorning, evening, morning].sorted() == [morning, evening, nextMorning])
  }
}
