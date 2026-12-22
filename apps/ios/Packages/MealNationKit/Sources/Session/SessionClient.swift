import Foundation

/// What the app needs from auth: email-code sign-in (ADR-0014), a session that survives launches,
/// and sign-out. `SupabaseBackend` implements it with supabase-swift; tests use a fake.
public protocol SessionClient: Sendable {
  /// The user of the session stored on this device, if it is still valid.
  func restoredUserID() async -> UUID?
  /// Emails a 6-digit code, creating an unconfirmed auth user for a new email.
  func sendCode(to email: String) async throws(SessionError)
  /// Signs in with the code. The first successful code confirms the email, which creates the
  /// user's profile and household of one in the database.
  func verify(email: String, code: String) async throws(SessionError) -> UUID
  func signOut() async throws(SessionError)
}

/// Why sign-in or sign-out failed.
public enum SessionError: Error, Equatable, Sendable {
  /// The code is wrong or has expired; the server does not say which.
  case wrongCode
  /// The device has no network at all.
  case offline
  /// The server gave no answer: it is down, or nothing listens at its address.
  case serverUnreachable
  /// Anything else, such as an error the server reports.
  case failed
}
