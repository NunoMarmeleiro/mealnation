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
  let client: any SessionClient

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

  func signedIn(userID: UUID) {
    state = .signedIn(userID: userID)
  }
}
