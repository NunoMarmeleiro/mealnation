import Common
import Foundation
import Observation

/// The household whose week plan the app shows. The shell answers, because features don't import each
/// other (ADR-0018). Asked before every request, so a failed lookup is simply tried again.
public typealias CurrentHouseholdID = @MainActor () async throws(WeekPlanError) -> UUID

/// The calendar: which three days are on screen, their meals, and what the wall clock shows now.
@MainActor @Observable
public final class CalendarViewModel {
  /// A request to bring a time on screen. Two jumps to the same time are different requests.
  public struct Jump: Equatable, Sendable {
    let number: Int
    public let time: WallClockTime
  }

  public private(set) var now: WallClockTime
  /// The first day on screen.
  public private(set) var leadingDay: Day
  public private(set) var jump: Jump?
  public private(set) var errorMessage: String?
  public let days: CalendarDays

  /// Kept when a reload fails, since slightly old data beats a blank screen.
  private var meals: [Meal.ID: Meal] = [:]
  private var loadedDays: Set<Day> = []
  /// Counts the reads and saves, so that only an answer newer than all of them is shown.
  @ObservationIgnored private var latestRequest = 0

  private let repository: any WeekPlanRepository
  private let householdID: CurrentHouseholdID
  private let clock: @MainActor () -> WallClockTime

  /// Days loaded on each side of the screen, so that a swipe shows its meals at once.
  private static let margin = 7

  public init(
    repository: any WeekPlanRepository,
    householdID: @escaping CurrentHouseholdID,
    clock: @escaping @MainActor () -> WallClockTime = {
      WallClockTime(.now, in: .autoupdatingCurrent)
    }
  ) {
    self.repository = repository
    self.householdID = householdID
    self.clock = clock
    let now = clock()
    self.now = now
    leadingDay = now.day
    days = CalendarDays(around: now.day)
  }

  public var visibleDays: [Day] {
    (0..<CalendarDays.visible).map { leadingDay.adding(days: $0) }
  }

  /// Whether a day on screen has never been loaded, so an empty column says nothing yet.
  public var isLoading: Bool {
    errorMessage == nil && !loadedDays.isSuperset(of: visibleDays)
  }

  public func blocks(on day: Day) -> [MealBlock] {
    MealBlock.blocks(on: day, of: Array(meals.values))
  }

  public func isPast(_ meal: Meal) -> Bool { meal.endsAt <= now }

  /// Loads the days on screen and around them.
  public func load() async {
    latestRequest += 1
    let request = latestRequest
    let shown =
      leadingDay.adding(
        days: -Self.margin)...leadingDay.adding(
        days: CalendarDays.visible - 1 + Self.margin)
    // A meal from the day before may go on after midnight.
    let read = shown.lowerBound.adding(days: -1)...shown.upperBound
    do throws(WeekPlanError) {
      let answer = try await repository.meals(householdID: householdID(), days: read)
      guard request == latestRequest else { return }
      meals = meals.filter { !read.contains($0.value.eatsAt.day) }
      for meal in answer { meals[meal.id] = meal }
      let dayCount = shown.lowerBound.days(until: shown.upperBound)
      loadedDays.formUnion((0...dayCount).map { shown.lowerBound.adding(days: $0) })
      errorMessage = nil
    } catch {
      guard request == latestRequest, !Task.isCancelled else { return }
      switch error {
      case .request(let failure):
        errorMessage = failure.message(couldNot: "load your meals")
      case .dishWithoutName:
        errorMessage = RequestFailure.failed.message(couldNot: "load your meals")
      }
    }
  }

  /// Saves the meal and shows it, moving to its day if that isn't on screen. Load again afterwards,
  /// because an answer still on its way may be from before the save and is then ignored.
  public func save(_ meal: Meal) async throws(WeekPlanError) {
    try await repository.save(meal, householdID: householdID())
    latestRequest += 1
    meals[meal.id] = meal
    if !visibleDays.contains(meal.eatsAt.day) { leadingDay = days.leading(meal.eatsAt.day) }
    jump(to: meal.eatsAt)
  }

  /// The user swiped until `day` was the first on screen.
  public func swiped(to day: Day) {
    guard day != leadingDay else { return }
    leadingDay = day
  }

  public func showToday() {
    updateNow()
    leadingDay = days.leading(now.day)
    jump(to: now)
  }

  /// Reads the clock again. A calendar left open on today moves on to the new day.
  public func updateNow() {
    let time = clock()
    guard time != now else { return }
    let wasOnToday = leadingDay == now.day
    let isNewDay = time.day != now.day
    now = time
    if wasOnToday && isNewDay { showToday() }
  }

  private func jump(to time: WallClockTime) {
    jump = Jump(number: (jump?.number ?? 0) + 1, time: time)
  }
}
