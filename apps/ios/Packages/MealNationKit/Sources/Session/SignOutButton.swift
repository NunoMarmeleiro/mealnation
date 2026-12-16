import SwiftUI

/// Ends the session on this device and returns to sign-in.
public struct SignOutButton: View {
  let session: SessionStore

  public init(session: SessionStore) {
    self.session = session
  }

  public var body: some View {
    Button("Sign out", role: .destructive) { Task { await session.signOut() } }
  }
}
