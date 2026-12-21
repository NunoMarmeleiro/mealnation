import Domain
import Settings

/// Answers with `user`, or throws when `user` is nil.
actor FakeProfileRepository: ProfileRepository {
  struct Failure: Error {}

  var user: SignedInUser?

  init(user: SignedInUser?) {
    self.user = user
  }

  func setUser(_ user: SignedInUser?) { self.user = user }

  func signedInUser() async throws -> SignedInUser {
    guard let user else { throw Failure() }
    return user
  }
}
