import Foundation
import Session
import Supabase

/// `SessionClient` on supabase-swift. The session is stored in the Keychain by default, so it
/// survives app launches; supabase-swift refreshes it when it expires.
public final class SupabaseSessionClient: SessionClient {
  /// The shared client, also for table reads and writes under RLS.
  public let supabase: SupabaseClient

  public init(
    config: SupabaseConfig,
    storage: any AuthLocalStorage = AuthClient.Configuration.defaultLocalStorage
  ) {
    supabase = SupabaseClient(
      supabaseURL: config.url,
      supabaseKey: config.publishableKey,
      options: SupabaseClientOptions(
        auth: .init(storage: storage, emitLocalSessionAsInitialSession: true)))
  }

  /// Reads the stored session without refreshing it, so a launch offline or with an expired
  /// access token stays signed in; supabase-swift refreshes it once the server is reachable.
  public func restoredUserID() async -> UUID? {
    supabase.auth.currentSession?.user.id
  }

  public func sendCode(to email: String) async throws {
    try await supabase.auth.signInWithOTP(email: email, shouldCreateUser: true)
  }

  public func verify(email: String, code: String) async throws -> UUID {
    try await supabase.auth.verifyOTP(email: email, token: code, type: .email).user.id
  }

  public func signOut() async throws {
    try await supabase.auth.signOut()
  }
}
