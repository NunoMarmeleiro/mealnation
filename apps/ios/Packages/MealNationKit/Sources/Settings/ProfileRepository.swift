import Domain

/// Where the Settings tab reads the signed-in user from. `SupabaseBackend` implements it.
public protocol ProfileRepository: Sendable {
  func signedInUser() async throws(ProfileError) -> SignedInUser
}

/// Why the signed-in user could not be read.
public enum ProfileError: Error, Equatable, Sendable {
  /// No session, or one the server no longer accepts.
  case signedOut
  /// Anything else, such as no connection or a server error.
  case failed
}
