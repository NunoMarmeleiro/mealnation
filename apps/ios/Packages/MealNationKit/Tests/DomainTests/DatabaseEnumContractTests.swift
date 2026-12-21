import Domain
import Testing

/// Raw values are a contract with the Postgres enums: changing one breaks decoding.
@Suite struct DatabaseEnumContractTests {
  @Test func stockLocationRawValues() {
    #expect(StockLocation.allCases.map(\.rawValue) == ["pantry", "fridge", "freezer"])
  }

  @Test func measureUnitRawValues() {
    #expect(MeasureUnit.allCases.map(\.rawValue) == ["g", "ml", "unit"])
  }

  @Test func dietTypeRawValues() {
    #expect(
      DietType.allCases.map(\.rawValue) == ["omnivore", "pescatarian", "vegetarian", "vegan"])
  }

  @Test func householdRoleRawValues() {
    #expect(HouseholdRole.allCases.map(\.rawValue) == ["owner", "member"])
  }
}
