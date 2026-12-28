import Foundation
import PlanFeature
import Testing

/// Where the blocks of one day go: from which minute to which, and in which lane of the column.
@Suite struct MealBlockTests {
  @Test func aBlockCoversTheTimeSpentEating() {
    let blocks = blocks(on: monday, [meal("Soup", at: "14:00")])
    #expect(blocks == ["Soup 840-870 lane 1 of 1"])
  }

  @Test func leavesOutOtherDays() {
    #expect(blocks(on: tuesday, [meal("Soup", at: "14:00")]) == [])
  }

  @Test func overlappingMealsShareTheColumn() {
    let blocks = blocks(
      on: monday, [meal("Soup", at: "14:00", for: 60), meal("Toast", at: "14:30")])
    #expect(blocks == ["Soup 840-900 lane 1 of 2", "Toast 870-900 lane 2 of 2"])
  }

  @Test func mealsAtTheSameTimeShareTheColumn() {
    let meals = ["Soup", "Toast", "Tea"].map { meal($0, at: "14:00") }
    let blocks = MealBlock.blocks(on: monday, of: meals)
    #expect(blocks.map(\.lane) == [0, 1, 2])
    #expect(blocks.map(\.laneCount) == [3, 3, 3])
    // Reloading may bring them in another order; they must not swap places.
    #expect(MealBlock.blocks(on: monday, of: meals.reversed()) == blocks)
  }

  @Test func oneMealAfterAnotherKeepsTheWholeColumn() {
    let blocks = blocks(on: monday, [meal("Soup", at: "14:00"), meal("Tea", at: "14:30")])
    #expect(blocks == ["Soup 840-870 lane 1 of 1", "Tea 870-900 lane 1 of 1"])
  }

  /// Tea overlaps only Toast, but the three are one chain, so their lanes are equally wide.
  @Test func aFreedLaneIsUsedAgain() {
    let blocks = blocks(
      on: monday,
      [
        meal("Tea", at: "13:00", for: 60), meal("Soup", at: "12:00", for: 60),
        meal("Toast", at: "12:30", for: 60), meal("Dinner", at: "20:00"),
      ])
    #expect(
      blocks == [
        "Soup 720-780 lane 1 of 2", "Toast 750-810 lane 2 of 2", "Tea 780-840 lane 1 of 2",
        "Dinner 1200-1230 lane 1 of 1",
      ])
  }

  @Test func aMealPastMidnightGoesOnInTheNextDay() {
    let meals = [meal("Late snack", at: "23:30", for: 90)]
    #expect(blocks(on: monday, meals) == ["Late snack 1410-1440 lane 1 of 1"])
    #expect(blocks(on: tuesday, meals) == ["Late snack 0-60 lane 1 of 1"])
  }

  @Test func aMealUntilMidnightStaysInItsDay() {
    let meals = [meal("Late snack", at: "23:30")]
    #expect(blocks(on: monday, meals) == ["Late snack 1410-1440 lane 1 of 1"])
    #expect(blocks(on: tuesday, meals) == [])
  }

  @Test func whatIsLeftAfterMidnightSharesTheColumnToo() {
    let blocks = blocks(
      on: tuesday,
      [meal("Late snack", at: "23:30", for: 60), meal("Tea", on: tuesday, at: "00:15")])
    #expect(blocks == ["Late snack 0-30 lane 1 of 2", "Tea 15-45 lane 2 of 2"])
  }

  /// One minute would be too thin to see or read.
  @Test func aSliverIsDrawnAsAQuarterOfAnHour() {
    let meals = [meal("Late snack", at: "23:59", for: 2)]
    #expect(blocks(on: monday, meals) == ["Late snack 1425-1440 lane 1 of 1"])
    #expect(blocks(on: tuesday, meals) == ["Late snack 0-15 lane 1 of 1"])
  }

  /// They don't overlap in time, but the snack is drawn from 23:45 and would cover the end of the tea.
  @Test func aSliverMovesBesideTheMealItWouldCover() {
    let blocks = blocks(
      on: monday, [meal("Tea", at: "23:20"), meal("Late snack", at: "23:55")])
    #expect(blocks == ["Tea 1400-1430 lane 1 of 2", "Late snack 1425-1440 lane 2 of 2"])
  }

  /// Lisbon's clocks skip 01:00 to 02:00 on this day, which the grid doesn't.
  @Test func aDayWhenTheClocksChangeIsLikeAnyOther() throws {
    let day = try #require(Day("2027-03-28"))
    let blocks = blocks(
      on: day,
      [meal("Late snack", on: day, at: "00:45"), meal("Soup", on: day, at: "14:00")])
    #expect(blocks == ["Late snack 45-75 lane 1 of 1", "Soup 840-870 lane 1 of 1"])
  }

  private func blocks(on day: Day, _ meals: [Meal]) -> [String] {
    MealBlock.blocks(on: day, of: meals).map {
      "\($0.meal.name) \($0.start)-\($0.end) lane \($0.lane + 1) of \($0.laneCount)"
    }
  }
}

let monday = Day("2026-12-28")!
let tuesday = Day("2026-12-29")!

func meal(_ name: String, on day: Day = monday, at time: String, for minutes: Int = 30) -> Meal {
  Meal(
    id: UUID(), eatsAt: WallClockTime(day: day, time: TimeOfDay(time)!), eatMinutes: minutes,
    dishes: [Dish(name: name)])
}
