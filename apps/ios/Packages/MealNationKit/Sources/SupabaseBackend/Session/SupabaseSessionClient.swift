import Foundation
import Session
import Supabase

/// `SessionClient` on supabase-swift, which stores the session and refreshes it when it expires.
public final class SupabaseSessionClient: SessionClient {
  private let supabase: SupabaseClient

  public init(connection: SupabaseConnection) {
    supabase = connection.client
  }

  /// supabase-swift starts with the stored session even if its access token has expired, and drops
  /// it only when the server refuses the refresh, so an offline launch stays signed in.
  public func signedInUserIDs() -> AsyncStream<UUID?> {
    let changes = supabase.auth.authStateChanges
    let (userIDs, continuation) = AsyncStream<UUID?>.makeStream()
    let task = Task {
      for await (_, session) in changes { continuation.yield(session?.user.id) }
      continuation.finish()
    }
    continuation.onTermination = { _ in task.cancel() }
    return userIDs
  }

  public func sendCode(to email: String) async throws(SessionError) {
    do {
      try await supabase.auth.signInWithOTP(email: email, shouldCreateUser: true)
    } catch {
      throw SessionError(error)
    }
  }

  public func verify(email: String, code: String) async throws(SessionError) {
    do {
      try await supabase.auth.verifyOTP(email: email, token: code, type: .email)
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
    guard case AuthError.api(_, let code, _, let response) = error else {
      self.init(RequestFailure(error))
      return
    }
    if code == .otpExpired {
      self = .wrongCode
    } else {
      self.init(RequestFailure(statusCode: response.statusCode))
    }
  }

  private init(_ failure: RequestFailure) {
    switch failure {
    case .offline: self = .offline
    case .serverUnreachable: self = .serverUnreachable
    case .other: self = .failed
    }
  }
}
