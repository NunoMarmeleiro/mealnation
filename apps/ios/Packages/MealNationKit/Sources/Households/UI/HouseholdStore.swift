import Foundation

/// The household the app shows: the first of the user's, until sharing (F10) lets them choose. App-wide,
/// so it is looked up once per user, whichever screen asks first (ADR-0018).
@MainActor
public final class HouseholdStore {
  private typealias Answer = Result<UUID, HouseholdError>

  private let repository: any HouseholdRepository
  /// Tied to the user it is about, so nobody else can get its answer after signing in.
  private var lookup: (userID: UUID, task: Task<Answer, Never>)?

  public init(repository: any HouseholdRepository) {
    self.repository = repository
  }

  /// A failure isn't kept: the next call looks again.
  public func householdID(of userID: UUID) async throws(HouseholdError) -> UUID {
    let task = task(for: userID)
    let answer = await task.value
    // Another caller may have started a new lookup already.
    if case .failure = answer, lookup?.task == task { lookup = nil }
    return try answer.get()
  }

  /// The lookup under way or done for this user, or a new one. Cancelling a caller doesn't stop it,
  /// because others may wait for it too.
  private func task(for userID: UUID) -> Task<Answer, Never> {
    if let lookup, lookup.userID == userID { return lookup.task }
    let task = Task { [repository] in
      do throws(HouseholdError) {
        return Answer.success(try await repository.householdID(of: userID))
      } catch {
        return Answer.failure(error)
      }
    }
    lookup = (userID, task)
    return task
  }
}
