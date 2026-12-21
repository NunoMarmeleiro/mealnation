import Domain

/// Where the Settings tab reads the signed-in user from. `SupabaseBackend` implements it.
public protocol ProfileRepository: Sendable {
  func signedInUser() async throws -> SignedInUser
}
