import Foundation
import Supabase
import SupabaseBackend
import Testing

/// Launching with a stored session, without a reachable server. Needs no local Supabase.
@Suite struct RestoreSessionTests {
  /// Nothing listens on port 9, so every request fails as it would offline.
  static let offline = SupabaseConfig(
    url: URL(string: "http://127.0.0.1:9")!,
    publishableKey: "sb_publishable_offline")

  @Test func anExpiredSessionIsRestoredOffline() async throws {
    let userID = UUID()
    let expired = Session(
      accessToken: "expired-access-token",
      tokenType: "bearer",
      expiresIn: 3600,
      expiresAt: Date.now.addingTimeInterval(-3600).timeIntervalSince1970,
      refreshToken: "still-valid-refresh-token",
      user: User(
        id: userID, appMetadata: [:], userMetadata: [:], aud: "authenticated",
        createdAt: .now, updatedAt: .now))
    let storage = InMemoryAuthStorage()
    // supabase-swift's key for a client on 127.0.0.1.
    try storage.store(key: "sb-127-auth-token", value: JSONEncoder().encode(expired))

    let auth = SupabaseSessionClient(
      connection: SupabaseConnection(config: Self.offline, storage: storage))
    #expect(await auth.restoredUserID() == userID)
  }
}
