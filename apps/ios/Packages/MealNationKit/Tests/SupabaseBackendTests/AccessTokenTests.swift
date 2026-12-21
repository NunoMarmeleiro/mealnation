import SupabaseBackend
import Testing

/// The token the `api` client sends. Needs no local Supabase.
@Suite struct AccessTokenTests {
  @Test func isNilWhenNobodyIsSignedIn() async throws {
    let connection = SupabaseConnection(
      config: RestoreSessionTests.offline, storage: InMemoryAuthStorage())
    #expect(try await connection.accessToken() == nil)
  }
}
