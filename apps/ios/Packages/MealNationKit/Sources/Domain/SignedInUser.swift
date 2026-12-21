import Foundation

/// One user's personal settings. The name may be empty until the user sets it.
public struct Profile: Equatable, Sendable {
  public let id: UUID
  public let name: String?

  public init(id: UUID, name: String?) {
    self.id = id
    self.name = name
  }
}

/// That the signed-in user is a member of a household, and in which role.
public struct Membership: Equatable, Sendable {
  public let householdID: UUID
  public let role: HouseholdRole

  public init(householdID: UUID, role: HouseholdRole) {
    self.householdID = householdID
    self.role = role
  }
}

/// The signed-in user's profile and every household they are a member of (at least one).
public struct SignedInUser: Equatable, Sendable {
  public let profile: Profile
  public let memberships: [Membership]

  public init(profile: Profile, memberships: [Membership]) {
    self.profile = profile
    self.memberships = memberships
  }
}
