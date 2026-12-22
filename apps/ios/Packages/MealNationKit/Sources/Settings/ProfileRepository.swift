import Domain

/// Where the Settings tab reads the signed-in user from. `SupabaseBackend` implements it.
public protocol ProfileRepository: Sendable {
  func signedInUser() async throws(ProfileError) -> SignedInUser
}

/// Why the signed-in user could not be read.
public enum ProfileError: Error, Equatable, Sendable {
  /// No session, or one the server no longer accepts.
  case signedOut
  /// The device has no network at all.
  case offline
  /// The server gave no answer: it is down, or nothing listens at its address.
  case serverUnreachable
  /// Anything else, such as an error the server reports.
  case failed
}
