import Settings

/// Answers with `user`, or throws `failure` when `user` is nil.
actor FakeProfileRepository: ProfileRepository {
  var user: SignedInUser?
  var failure: ProfileError

  init(user: SignedInUser?, failure: ProfileError = .request(.failed)) {
    self.user = user
    self.failure = failure
  }

  func setUser(_ user: SignedInUser?, failure: ProfileError = .request(.failed)) {
    self.user = user
    self.failure = failure
  }

  func signedInUser() async throws(ProfileError) -> SignedInUser {
    guard let user else { throw failure }
    return user
  }
}
