import Foundation

/// A user who belongs to a household, as its owner or as an ordinary member.
public struct Member: Equatable, Sendable {
  public let householdID: UUID
  public let role: HouseholdRole

  public init(householdID: UUID, role: HouseholdRole) {
    self.householdID = householdID
    self.role = role
  }
}
