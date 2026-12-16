import Foundation

/// What the app needs from auth: email-code sign-in (ADR-0014), a session that survives launches,
/// and sign-out. `SupabaseBackend` implements it with supabase-swift; tests use a fake.
public protocol SessionClient: Sendable {
  /// The user of the session stored on this device, if it is still valid.
  func restoredUserID() async -> UUID?
  /// Emails a 6-digit code, creating an unconfirmed auth user for a new email.
  func sendCode(to email: String) async throws
  /// Signs in with the code. The first successful code confirms the email, which creates the
  /// user's profile and household of one in the database.
  func verify(email: String, code: String) async throws -> UUID
  func signOut() async throws
}
