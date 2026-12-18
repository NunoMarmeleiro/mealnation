import Foundation
import Session
import Supabase

/// `SessionClient` on supabase-swift, which stores the session and refreshes it when it expires.
public final class SupabaseSessionClient: SessionClient {
  private let supabase: SupabaseClient

  public init(connection: SupabaseConnection) {
    supabase = connection.client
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
