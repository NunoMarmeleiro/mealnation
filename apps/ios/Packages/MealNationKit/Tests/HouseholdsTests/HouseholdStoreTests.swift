import Foundation
import Households
import Testing

@MainActor @Suite struct HouseholdStoreTests {
  let ada = UUID()
  let grace = UUID()
  let repository = FakeHouseholdRepository()

  @Test func remembersTheHouseholdOfTheUser() async throws {
    let store = HouseholdStore(repository: repository)
    let first = try await store.householdID(of: ada)
    // Known by now, so being offline doesn't matter.
    await repository.fail(with: .request(.offline))
    #expect(try await store.householdID(of: ada) == first)
  }

  @Test func looksAgainAfterAFailure() async throws {
    let store = HouseholdStore(repository: repository)
    await repository.fail(with: .request(.offline))
    await #expect(throws: HouseholdError.request(.offline)) {
      try await store.householdID(of: ada)
    }
    await repository.fail(with: nil)
    #expect(try await store.householdID(of: ada) == repository.household(of: ada))
  }

  @Test func anotherUserNeverGetsTheHouseholdOfTheFirst() async throws {
    let store = HouseholdStore(repository: repository)
    let adas = try await store.householdID(of: ada)
    let graces = try await store.householdID(of: grace)
    #expect(graces != adas)
    #expect(graces == repository.household(of: grace))
    #expect(try await store.householdID(of: ada) == adas)
  }

  /// Ada signs out and Grace signs in before the answer about Ada arrives.
  @Test func aLateAnswerAboutTheFirstUserStaysWithThatUser() async throws {
    await repository.holdAnswers()
    let store = HouseholdStore(repository: repository)
    let adas = Task { try await store.householdID(of: ada) }
    await repository.waitForLookups(1)
    let graces = Task { try await store.householdID(of: grace) }
    await repository.waitForLookups(2)
    await repository.release(1)
    #expect(try await graces.value == repository.household(of: grace))
    await repository.release(0)
    #expect(try await adas.value == repository.household(of: ada))

    // The answer about Ada didn't replace the one about Grace.
    await repository.releaseNew()
    await repository.fail(with: .request(.offline))
    #expect(try await store.householdID(of: grace) == repository.household(of: grace))
  }

  /// The calendar's first load and a first save may both need it at the same time.
  @Test func usesAtTheSameTimeShareOneLookup() async throws {
    await repository.holdAnswers()
    let store = HouseholdStore(repository: repository)
    let load = Task { try await store.householdID(of: ada) }
    await repository.waitForLookups(1)
    let save = Task { try await store.householdID(of: ada) }
    // Swiping on cancels the load, which must not fail the save.
    load.cancel()
    await Task.yield()
    await repository.releaseAll()
    #expect(try await save.value == repository.household(of: ada))
    #expect(await repository.lookups == 1)
  }
}

/// Every user has a household of their own.
actor FakeHouseholdRepository: HouseholdRepository {
  private(set) var lookups = 0
  private var failure: HouseholdError?
  private var holdsAnswers = false
  private var held: [CheckedContinuation<Void, Never>] = []

  func fail(with failure: HouseholdError?) { self.failure = failure }
  func holdAnswers() { holdsAnswers = true }

  /// Lets the answer to the lookup numbered `index`, from 0, go out.
  func release(_ index: Int) { held[index].resume() }

  /// Stops holding the answers still to come.
  func releaseNew() { holdsAnswers = false }

  func releaseAll() {
    releaseNew()
    for answer in held { answer.resume() }
  }

  /// Returns once `count` lookups wait for their answer.
  func waitForLookups(_ count: Int) async {
    while held.count < count { await Task.yield() }
  }

  /// The user's ID with its last byte flipped.
  nonisolated func household(of userID: UUID) -> UUID {
    var bytes = userID.uuid
    bytes.15 ^= 0xFF
    return UUID(uuid: bytes)
  }

  func householdID(of userID: UUID) async throws(HouseholdError) -> UUID {
    lookups += 1
    let failure = failure
    if holdsAnswers { await withCheckedContinuation { held.append($0) } }
    if let failure { throw failure }
    return household(of: userID)
  }
}
