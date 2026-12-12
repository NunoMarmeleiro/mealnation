/// The base diet of a profile. Raw values match the Postgres enum `diet_type`.
/// Allergies and exclusions are stored separately on the diet profile.
public enum DietType: String, CaseIterable, Codable, Sendable {
  case omnivore
  case pescatarian
  case vegetarian
  case vegan
}
