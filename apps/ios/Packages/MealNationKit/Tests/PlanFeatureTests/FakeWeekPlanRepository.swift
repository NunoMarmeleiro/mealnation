import Foundation
import PlanFeature

/// A household's meals in memory. It can fail, lose the response to a save, and hold its answers so
/// that a test decides their order.
actor FakeWeekPlanRepository: WeekPlanRepository {
  private(set) var saved: [Meal]
  private var failure: WeekPlanError?
  private var losesSaveResponses = false
  private var holdsAnswers = false
  private var held: [CheckedContinuation<Void, Never>?] = []

  private let household = UUID()

  init(_ meals: [Meal] = [], failure: WeekPlanError? = nil) {
    saved = meals
    self.failure = failure
  }

  func set(_ meals: [Meal]) { saved = meals }
  func fail(with failure: WeekPlanError?) { self.failure = failure }
  func loseSaveResponses(_ loses: Bool) { losesSaveResponses = loses }
  func holdAnswers() { holdsAnswers = true }

  /// Lets the answer to the read numbered `index`, from 0, go out.
  func release(_ index: Int) {
    held[index]?.resume()
    held[index] = nil
  }

  /// Returns once `count` reads wait for their answer.
  func waitForReads(_ count: Int) async {
    while held.count < count { await Task.yield() }
  }

  func householdID() async throws(WeekPlanError) -> UUID {
    if let failure { throw failure }
    return household
  }

  func meals(householdID: UUID, days: ClosedRange<Day>) async throws(WeekPlanError) -> [Meal] {
    // Decided when asked, as a slow server would.
    let failure = failure
    let answer = saved.filter { days.contains($0.eatsAt.day) && householdID == household }
    if holdsAnswers {
      await withCheckedContinuation { held.append($0) }
    }
    if let failure { throw failure }
    return answer
  }

  func save(_ meal: Meal, householdID: UUID) async throws(WeekPlanError) {
    if let failure { throw failure }
    saved.removeAll { $0.id == meal.id }
    saved.append(meal)
    if losesSaveResponses { throw .request(.serverUnreachable) }
  }
}
