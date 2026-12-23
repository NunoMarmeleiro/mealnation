import Foundation
import Session

/// Stands in for Supabase Auth: one stored session at most, one valid code per email.
actor FakeSessionClient: SessionClient {
  private var storedUserID: UUID?
  private let validCode = "123456"
  private var failure: SessionError?
  private var followers: [AsyncStream<UUID?>.Continuation] = []
  private(set) var codesSentTo: [String] = []
  private(set) var signOutCount = 0
  let userID = UUID()

  init(storedUserID: UUID? = nil) {
    self.storedUserID = storedUserID
  }

  /// Makes every action fail with this error.
  func fail(with error: SessionError) { failure = error }

  /// What a refused token refresh does.
  func endSession() { store(nil) }

  nonisolated func signedInUserIDs() -> AsyncStream<UUID?> {
    let (userIDs, continuation) = AsyncStream<UUID?>.makeStream()
    Task { await add(continuation) }
    return userIDs
  }

  func sendCode(to email: String) async throws(SessionError) {
    if let failure { throw failure }
    codesSentTo.append(email)
  }

  func verify(email: String, code: String) async throws(SessionError) {
    if let failure { throw failure }
    guard codesSentTo.last == email, code == validCode else { throw .wrongCode }
    store(userID)
  }

  func signOut() async throws(SessionError) {
    signOutCount += 1
    store(nil)
    if let failure { throw failure }
  }

  private func add(_ follower: AsyncStream<UUID?>.Continuation) {
    followers.append(follower)
    follower.yield(storedUserID)
  }

  private func store(_ userID: UUID?) {
    storedUserID = userID
    for follower in followers { follower.yield(userID) }
  }
}

extension SessionStore {
  /// Waits until `state` is `expected`, for at most 5 seconds; the caller then checks it.
  func wait(for expected: State) async {
    let deadline = ContinuousClock.now + .seconds(5)
    while state != expected, ContinuousClock.now < deadline {
      try? await Task.sleep(for: .milliseconds(2))
    }
  }
}
