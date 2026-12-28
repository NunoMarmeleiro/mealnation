import Foundation
import PlanFeature
import Testing

/// Between points on the hour grid and the times and days they stand for.
@Suite struct GridGeometryTests {
  let hours = HourScale(hourHeight: 64)

  @Test func everyHourHasTheSameHeight() {
    #expect(hours.height == 1536)
    #expect(hours.y(ofMinute: 0) == 0)
    #expect(hours.y(ofMinute: 90) == 96)
    #expect(hours.y(ofMinute: 1440) == 1536)
  }

  @Test(arguments: [
    (896.0, "14:00"), (902.0, "14:00"), (905.0, "14:15"), (928.0, "14:30"),
    (0.0, "00:00"), (-20.0, "00:00"), (1535.0, "23:45"), (1600.0, "23:45"),
  ])
  func aTapMeansTheNearestQuarterOfAnHour(y: Double, time: String) {
    #expect(hours.time(atY: y).text == time)
  }

  let days = CalendarDays(around: Day("2026-12-28")!)

  @Test func reachesAYearBackAndTwoAhead() {
    #expect(days.all.lowerBound.text == "2025-12-28")
    #expect(days.all.upperBound.text == "2028-12-27")
    #expect(days.count == 1096)
  }

  @Test func daysAndColumnsMatch() throws {
    let today = try #require(Day("2026-12-28"))
    #expect(days.index(of: today) == 365)
    #expect(days.day(at: 365) == today)
    #expect(days.day(at: 366).text == "2026-12-29")
  }

  /// Three columns must always be filled.
  @Test func theLastDayCannotLead() throws {
    #expect(days.leading(try #require(Day("2028-12-27"))).text == "2028-12-25")
    #expect(days.leading(try #require(Day("2020-01-01"))).text == "2025-12-28")
    #expect(days.leading(try #require(Day("2026-12-28"))).text == "2026-12-28")
  }

  var columns: ColumnScale { ColumnScale(days: days, columnWidth: 100) }

  @Test func everyDayHasTheSameWidth() {
    #expect(columns.width == 109_600)
    #expect(columns.x(ofColumn: 0) == 0)
    #expect(columns.x(ofColumn: 365) == 36_500)
  }

  /// Scrolling bounces past both ends, where there is no day.
  @Test(arguments: [
    (1000.0, 10), (1049.0, 10), (1051.0, 11), (-80.0, 0), (109_300.0, 1093), (109_580.0, 1093),
  ])
  func theFirstColumnOnScreenIsTheNearest(x: Double, column: Int) {
    #expect(columns.firstColumn(atX: x) == column)
  }

  /// The swipe starts with day 10 in front, at 1000.
  @Test(arguments: [
    (1060.0, 11), (940.0, 9),
    // A hard flick would glide over several days.
    (1900.0, 11), (100.0, 9),
    // Too short to be a swipe.
    (1010.0, 10), (990.0, 10),
  ])
  func aSwipeMovesOneDay(to x: Double, column: Int) {
    #expect(columns.firstColumn(swipingFrom: 1000, to: x) == column)
  }

  @Test func aSwipeStopsAtTheEnds() {
    #expect(columns.firstColumn(swipingFrom: 0, to: -300) == 0)
    #expect(columns.firstColumn(swipingFrom: 109_300, to: 109_900) == 1093)
  }
}
