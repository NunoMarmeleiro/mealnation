import Foundation
import Observation

/// Whether a user is signed in on this device. The app shows the tabs only when signed in, so no
/// other feature handles a session that ends (ADR-0018).
@MainActor @Observable
public final class SessionStore {
  public enum State: Equatable, Sendable {
    /// Checking for a session stored by an earlier launch.
    case restoring
    /// `sessionEnded` when the server ended the session, rather than the user signing out.
    case signedOut(sessionEnded: Bool)
    case signedIn(userID: UUID)
  }

  public private(set) var state: State = .restoring
  private let client: any SessionClient
  private var userSignedOut = false

  public init(client: any SessionClient) {
    self.client = client
  }

  /// Keeps `state` up to date until the calling task is cancelled. The app shell runs it for as long
  /// as the app does; nothing else changes `state`.
  public func follow() async {
    for await userID in client.signedInUserIDs() {
      if let userID {
        state = .signedIn(userID: userID)
      } else if case .signedOut = state {
        continue
      } else {
        state = .signedOut(sessionEnded: state != .restoring && !userSignedOut)
      }
    }
  }

  /// Ends the session on this device, also when the server can't be reached.
  public func signOut() async {
    userSignedOut = true
    try? await client.signOut()
  }

  /// Emails a 6-digit code to `email`.
  func sendCode(to email: String) async throws(SessionError) {
    try await client.sendCode(to: email)
  }

  /// Signs in with the code emailed to `email`. Throws, and stays signed out, if it is wrong.
  func verify(email: String, code: String) async throws(SessionError) {
    userSignedOut = false
    try await client.verify(email: email, code: code)
  }
}
