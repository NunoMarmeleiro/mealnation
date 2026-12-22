import Foundation
import Session

/// Stands in for Supabase Auth: one stored session at most, one valid code per email.
actor FakeSessionClient: SessionClient {
  var storedUserID: UUID?
  var validCode = "123456"
  private var failure: SessionError?
  private(set) var codesSentTo: [String] = []
  private(set) var signOutCount = 0
  let userID = UUID()

  init(storedUserID: UUID? = nil) {
    self.storedUserID = storedUserID
  }

  /// Makes sending and verifying codes fail with this error.
  func fail(with error: SessionError) { failure = error }

  func restoredUserID() async -> UUID? { storedUserID }

  func sendCode(to email: String) async throws(SessionError) {
    if let failure { throw failure }
    codesSentTo.append(email)
  }

  func verify(email: String, code: String) async throws(SessionError) -> UUID {
    if let failure { throw failure }
    guard codesSentTo.last == email, code == validCode else { throw .wrongCode }
    storedUserID = userID
    return userID
  }

  func signOut() async throws(SessionError) {
    signOutCount += 1
    storedUserID = nil
  }
}
