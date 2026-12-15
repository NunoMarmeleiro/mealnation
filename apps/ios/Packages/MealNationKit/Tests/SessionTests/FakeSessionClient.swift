import Foundation
import Session

/// Stands in for Supabase Auth: one stored session at most, one valid code per email.
actor FakeSessionClient: SessionClient {
  struct Failure: Error {}

  var storedUserID: UUID?
  var validCode = "123456"
  var failSendingCode = false
  private(set) var codesSentTo: [String] = []
  private(set) var signOutCount = 0
  let userID = UUID()

  init(storedUserID: UUID? = nil) {
    self.storedUserID = storedUserID
  }

  func setFailSendingCode(_ fail: Bool) { failSendingCode = fail }

  func restoredUserID() async -> UUID? { storedUserID }

  func sendCode(to email: String) async throws {
    if failSendingCode { throw Failure() }
    codesSentTo.append(email)
  }

  func verify(email: String, code: String) async throws -> UUID {
    guard codesSentTo.last == email, code == validCode else { throw Failure() }
    storedUserID = userID
    return userID
  }

  func signOut() async throws {
    signOutCount += 1
    storedUserID = nil
  }
}
