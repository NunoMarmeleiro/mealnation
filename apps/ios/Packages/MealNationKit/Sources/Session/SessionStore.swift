import Foundation
import Observation

/// Whether a user is signed in on this device. The app shows the tabs only when signed in.
@MainActor @Observable
public final class SessionStore {
  public enum State: Equatable, Sendable {
    /// Checking for a session stored by an earlier launch.
    case restoring
    case signedOut
    case signedIn(userID: UUID)
  }

  public private(set) var state: State = .restoring
  private let client: any SessionClient

  public init(client: any SessionClient) {
    self.client = client
  }

  /// Picks up the session stored by an earlier launch, if any.
  public func restore() async {
    if let userID = await client.restoredUserID() {
      state = .signedIn(userID: userID)
    } else {
      state = .signedOut
    }
  }

  /// Ends the session on this device. The device shows sign-in even if the server could not be
  /// reached: supabase-swift removes the stored session either way.
  public func signOut() async {
    try? await client.signOut()
    state = .signedOut
  }

  /// Emails a 6-digit code to `email`.
  func sendCode(to email: String) async throws(SessionError) {
    try await client.sendCode(to: email)
  }

  /// Signs in with the code emailed to `email`. Throws, and stays signed out, if it is wrong.
  func verify(email: String, code: String) async throws(SessionError) {
    let userID = try await client.verify(email: email, code: code)
    state = .signedIn(userID: userID)
  }
}
