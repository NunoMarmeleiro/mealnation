import Settings
import Testing

/// Raw values are a contract with the Postgres enums: changing one breaks decoding.
@Suite struct DatabaseEnumContractTests {
  @Test func householdRoleRawValues() {
    #expect(HouseholdRole.allCases.map(\.rawValue) == ["owner", "member"])
  }
}
