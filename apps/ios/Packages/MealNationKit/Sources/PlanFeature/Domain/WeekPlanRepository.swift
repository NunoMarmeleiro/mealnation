import Common
import Foundation

/// Where the Plan tab reads and saves the household's meals. `SupabaseBackend` implements it.
public protocol WeekPlanRepository: Sendable {
  /// The household whose week plan the app shows.
  func householdID() async throws(WeekPlanError) -> UUID
  /// The meals that start on one of `days`.
  func meals(householdID: UUID, days: ClosedRange<Day>) async throws(WeekPlanError) -> [Meal]
  /// Adds the meal, or replaces the one with the same ID.
  func save(_ meal: Meal, householdID: UUID) async throws(WeekPlanError)
}

/// Why the week plan could not be read or changed.
public enum WeekPlanError: Error, Equatable, Sendable {
  case dishWithoutName
  case request(RequestFailure)
}
