import Common
import Foundation

/// Where the app finds a user's household. `SupabaseBackend` implements it.
public protocol HouseholdRepository: Sendable {
  /// The household that the user joined first, so always the same one.
  func householdID(of userID: UUID) async throws(HouseholdError) -> UUID
}

/// Why the household could not be found.
public enum HouseholdError: Error, Equatable, Sendable {
  case request(RequestFailure)
}
