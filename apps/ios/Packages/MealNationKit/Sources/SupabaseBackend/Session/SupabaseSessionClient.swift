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

  public func sendCode(to email: String) async throws(SessionError) {
    do {
      try await supabase.auth.signInWithOTP(email: email, shouldCreateUser: true)
    } catch {
      throw SessionError(error)
    }
  }

  public func verify(email: String, code: String) async throws(SessionError) -> UUID {
    do {
      return try await supabase.auth.verifyOTP(email: email, token: code, type: .email).user.id
    } catch {
      throw SessionError(error)
    }
  }

  public func signOut() async throws(SessionError) {
    do {
      try await supabase.auth.signOut()
    } catch {
      throw SessionError(error)
    }
  }
}

extension SessionError {
  /// Known errors to the feature's error, the rest to `.failed` (ADR-0018).
  fileprivate init(_ error: any Error) {
    if case AuthError.api(_, let code, _, let response) = error {
      switch (code, response.statusCode) {
      case (.otpExpired, _): self = .wrongCode
      // The gateway answers these itself when Auth is down or silent.
      case (_, 503), (_, 504): self = .serverUnreachable
      default: self = .failed
      }
      return
    }
    switch RequestFailure(error) {
    case .offline: self = .offline
    case .serverUnreachable: self = .serverUnreachable
    case .other: self = .failed
    }
  }
}
