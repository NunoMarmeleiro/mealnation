/// The signed-in user's profile, and the user as a member of each of their households (at least one).
public struct SignedInUser: Equatable, Sendable {
  public let profile: Profile
  public let households: [Member]

  public init(profile: Profile, households: [Member]) {
    self.profile = profile
    self.households = households
  }
}
