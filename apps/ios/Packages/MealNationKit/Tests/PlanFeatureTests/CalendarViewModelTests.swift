import Foundation
import PlanFeature
import Testing

@MainActor @Suite struct CalendarViewModelTests {
  let wall = Wall("2026-12-28", "12:00")

  @Test func opensOnThreeDaysStartingToday() {
    let viewModel = calendar(FakeWeekPlanRepository())
    #expect(viewModel.visibleDays.map(\.text) == ["2026-12-28", "2026-12-29", "2026-12-30"])
  }

  @Test func showsTheMealsOnceLoaded() async {
    let viewModel = calendar(
      FakeWeekPlanRepository([meal("Soup", at: "14:00"), meal("Tofu", on: tuesday, at: "20:00")]))
    #expect(viewModel.isLoading)
    await viewModel.load()
    #expect(!viewModel.isLoading)
    #expect(viewModel.names(on: monday) == ["Soup"])
    #expect(viewModel.names(on: tuesday) == ["Tofu"])
    #expect(viewModel.errorMessage == nil)
  }

  @Test func showsTheEndOfAMealFromTheDayBefore() async {
    let sunday = monday.adding(days: -1)
    let viewModel = calendar(
      FakeWeekPlanRepository([meal("Late snack", on: sunday, at: "23:45")]))
    await viewModel.load()
    #expect(viewModel.names(on: monday) == ["Late snack"])
  }

  /// A swipe shows the next day at once, not after a request.
  @Test func hasTheNextDaysReadyBeforeASwipe() async {
    let viewModel = calendar(
      FakeWeekPlanRepository([meal("Soup", on: monday.adding(days: 5), at: "14:00")]))
    await viewModel.load()
    viewModel.swiped(to: monday.adding(days: 3))
    #expect(!viewModel.isLoading)
    #expect(viewModel.names(on: monday.adding(days: 5)) == ["Soup"])
  }

  @Test func loadsFarAwayDays() async {
    let summer = Day("2026-07-06")!
    let viewModel = calendar(FakeWeekPlanRepository([meal("Soup", on: summer, at: "14:00")]))
    await viewModel.load()
    viewModel.swiped(to: summer)
    #expect(viewModel.isLoading)
    await viewModel.load()
    #expect(!viewModel.isLoading)
    #expect(viewModel.names(on: summer) == ["Soup"])
  }

  @Test(arguments: [
    (
      WeekPlanError.request(.offline),
      "Couldn't load your meals. Check your connection, then try again."
    ),
    (.request(.serverUnreachable), "Couldn't reach the server. Try again in a few minutes."),
    (.request(.failed), "Couldn't load your meals. Try again in a few minutes."),
  ])
  func explainsAFailedLoad(failure: WeekPlanError, message: String) async {
    let viewModel = calendar(FakeWeekPlanRepository(failure: failure))
    await viewModel.load()
    #expect(viewModel.errorMessage == message)
    #expect(!viewModel.isLoading)
  }

  /// The first load needs the household, so this is what "Try again" does after an offline launch.
  @Test func loadsAfterTheHouseholdCouldNotBeFound() async {
    let repository = FakeWeekPlanRepository([meal("Soup", at: "14:00")])
    var household: Result<UUID, WeekPlanError> = .failure(.request(.offline))
    let viewModel = CalendarViewModel(
      repository: repository,
      householdID: { () async throws(WeekPlanError) in try household.get() },
      clock: { [wall] in wall.time })
    await viewModel.load()
    #expect(
      viewModel.errorMessage == "Couldn't load your meals. Check your connection, then try again.")

    household = .success(repository.household)
    await viewModel.load()
    #expect(viewModel.errorMessage == nil)
    #expect(viewModel.names(on: monday) == ["Soup"])
  }

  @Test func keepsTheMealsWhenAReloadFails() async {
    let repository = FakeWeekPlanRepository([meal("Soup", at: "14:00")])
    let viewModel = calendar(repository)
    await viewModel.load()
    await repository.fail(with: .request(.offline))
    await viewModel.load()
    #expect(viewModel.names(on: monday) == ["Soup"])
    #expect(viewModel.errorMessage != nil)
    await repository.fail(with: nil)
    await viewModel.load()
    #expect(viewModel.errorMessage == nil)
  }

  @Test func aReloadDropsWhatIsGone() async {
    let repository = FakeWeekPlanRepository([meal("Soup", at: "14:00")])
    let viewModel = calendar(repository)
    await viewModel.load()
    await repository.set([])
    await viewModel.load()
    #expect(viewModel.names(on: monday) == [])
  }

  @Test func aLateAnswerDoesNotReplaceANewerOne() async {
    let repository = FakeWeekPlanRepository([meal("Old", on: tuesday, at: "14:00")])
    await repository.holdAnswers()
    let viewModel = calendar(repository)
    let first = Task { await viewModel.load() }
    await repository.waitForReads(1)

    await repository.set([meal("New", on: tuesday, at: "14:00")])
    viewModel.swiped(to: tuesday)
    let second = Task { await viewModel.load() }
    await repository.waitForReads(2)

    await repository.release(1)
    await second.value
    await repository.release(0)
    await first.value
    #expect(viewModel.names(on: tuesday) == ["New"])
  }

  @Test func aLateFailureDoesNotHideANewerAnswer() async {
    let repository = FakeWeekPlanRepository([meal("Soup", at: "14:00")])
    await repository.holdAnswers()
    let viewModel = calendar(repository)
    await repository.fail(with: .request(.failed))
    let failing = Task { await viewModel.load() }
    await repository.waitForReads(1)
    await repository.fail(with: nil)
    let working = Task { await viewModel.load() }
    await repository.waitForReads(2)
    await repository.release(1)
    await working.value
    await repository.release(0)
    await failing.value
    #expect(viewModel.errorMessage == nil)
  }

  /// SwiftUI cancels the load when the user swipes on or leaves the tab.
  @Test func aCancelledLoadIsNotAFailure() async {
    let repository = FakeWeekPlanRepository(failure: .request(.failed))
    let viewModel = calendar(repository)
    let load = Task { await viewModel.load() }
    load.cancel()
    await load.value
    #expect(viewModel.errorMessage == nil)
  }

  @Test func aSavedMealShowsAtOnce() async throws {
    let repository = FakeWeekPlanRepository()
    let viewModel = calendar(repository)
    try await viewModel.save(meal("Soup", at: "14:00"))
    #expect(viewModel.names(on: monday) == ["Soup"])
    #expect(await repository.saved.map(\.name) == ["Soup"])
  }

  /// The read was answered before the save, so it doesn't know the meal.
  @Test func anAnswerFromBeforeASaveDoesNotHideTheMeal() async throws {
    let repository = FakeWeekPlanRepository()
    await repository.holdAnswers()
    let viewModel = calendar(repository)
    let load = Task { await viewModel.load() }
    await repository.waitForReads(1)
    try await viewModel.save(meal("Soup", at: "14:00"))
    await repository.release(0)
    await load.value
    #expect(viewModel.names(on: monday) == ["Soup"])
  }

  @Test func mealsMayOverlapAndBeInThePast() async throws {
    let viewModel = calendar(FakeWeekPlanRepository())
    let yesterday = monday.adding(days: -1)
    try await viewModel.save(meal("Soup", on: yesterday, at: "14:00"))
    try await viewModel.save(meal("Toast", on: yesterday, at: "14:15"))
    #expect(viewModel.blocks(on: yesterday).map(\.laneCount) == [2, 2])
    #expect(viewModel.visibleDays.first == yesterday)
  }

  @Test func aMealSavedOnAVisibleDayLeavesTheCalendarWhereItIs() async throws {
    let viewModel = calendar(FakeWeekPlanRepository())
    try await viewModel.save(meal("Soup", on: tuesday, at: "14:00"))
    #expect(viewModel.visibleDays.first == monday)
  }

  @Test func aRefusedSaveShowsNothing() async {
    let viewModel = calendar(FakeWeekPlanRepository(failure: .request(.offline)))
    await #expect(throws: WeekPlanError.request(.offline)) {
      try await viewModel.save(meal("Soup", at: "14:00"))
    }
    #expect(viewModel.names(on: monday) == [])
  }

  @Test func goesBackToToday() {
    let viewModel = calendar(FakeWeekPlanRepository())
    viewModel.swiped(to: monday.adding(days: 40))
    let jump = viewModel.jump
    viewModel.showToday()
    #expect(viewModel.visibleDays.first == monday)
    #expect(viewModel.jump != jump)
  }

  @Test func followsTheClock() {
    let viewModel = calendar(FakeWeekPlanRepository())
    wall.set("2026-12-28", "12:01")
    viewModel.updateNow()
    #expect(viewModel.now.time.text == "12:01")
  }

  @Test func startsAtTheNewDayAfterMidnight() {
    let viewModel = calendar(FakeWeekPlanRepository())
    wall.set("2026-12-29", "00:00")
    viewModel.updateNow()
    #expect(viewModel.visibleDays.first == tuesday)
  }

  @Test func midnightDoesNotMoveAUserLookingElsewhere() {
    let viewModel = calendar(FakeWeekPlanRepository())
    viewModel.swiped(to: monday.adding(days: 7))
    wall.set("2026-12-29", "00:00")
    viewModel.updateNow()
    #expect(viewModel.visibleDays.first == monday.adding(days: 7))
  }

  /// Flying from Lisbon to Tokyo moves now, and no meal.
  @Test func aMealStaysAtItsTimeWhenThePhoneChangesTimeZone() async {
    let viewModel = calendar(FakeWeekPlanRepository([meal("Soup", at: "14:00")]))
    await viewModel.load()
    wall.set("2026-12-28", "21:00")
    viewModel.updateNow()
    #expect(viewModel.blocks(on: monday).map(\.start) == [14 * 60])
    #expect(viewModel.now.time.text == "21:00")
  }

  @Test func aMealIsPastOnceItsTimeHasPassed() async {
    let viewModel = calendar(FakeWeekPlanRepository())
    #expect(viewModel.isPast(meal("Toast", at: "11:30")))
    #expect(!viewModel.isPast(meal("Soup", at: "11:45")))
  }

  private func calendar(_ repository: FakeWeekPlanRepository) -> CalendarViewModel {
    CalendarViewModel(
      repository: repository, householdID: repository.householdID, clock: { [wall] in wall.time })
  }
}

/// What the wall clock shows, set by the test.
@MainActor final class Wall {
  private(set) var time: WallClockTime

  init(_ day: String, _ time: String) {
    self.time = WallClockTime(day: Day(day)!, time: TimeOfDay(time)!)
  }

  func set(_ day: String, _ time: String) {
    self.time = WallClockTime(day: Day(day)!, time: TimeOfDay(time)!)
  }
}

extension CalendarViewModel {
  func names(on day: Day) -> [String] { blocks(on: day).map(\.meal.name) }
}
