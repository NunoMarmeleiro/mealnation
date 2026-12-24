/// What a member is in a household. Raw values match the Postgres enum `household_role`.
public enum HouseholdRole: String, CaseIterable, Codable, Sendable {
  case owner
  case member
}
