import Common
import Foundation
import Households
import SupabaseBackend
import Testing

/// Which household the app shows. Runs without Supabase: a stub answers.
@Suite struct SupabaseHouseholdRepositoryTests {
  private let userID = UUID(uuidString: "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f")!

  private func repository(at url: URL) -> SupabaseHouseholdRepository {
    SupabaseHouseholdRepository(
      connection: SupabaseConnection(
        config: SupabaseConfig(url: url, publishableKey: "sb_publishable_stub"),
        storage: InMemoryAuthStorage(), session: StubProtocol.session))
  }

  /// RLS also shows the other members of the user's households, so it isn't enough by itself.
  @Test func findsTheHouseholdThatThisUserJoinedFirst() async throws {
    let url = StubProtocol.url(
      answering: .response(
        status: 200, json: #"[{"household_id": "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b"}]"#))
    let found = try await repository(at: url).householdID(of: userID)
    #expect(found == UUID(uuidString: "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b"))

    let sent = try #require(StubProtocol.requests(to: url).first)
    let query = try #require(
      URLComponents(url: sent.url, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(sent.url.path() == "/rest/v1/household_members")
    #expect(
      query.first { $0.name == "user_id" }?.value?.lowercased()
        == "eq.6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f")
    #expect(query.first { $0.name == "order" }?.value?.hasPrefix("joined_at.asc") == true)
  }

  /// Every user has a household, so none at all means the read went wrong.
  @Test func failsWithoutAHousehold() async {
    let url = StubProtocol.url(answering: .response(status: 200, json: "[]"))
    await #expect(throws: HouseholdError.request(.failed)) {
      try await repository(at: url).householdID(of: userID)
    }
  }

  @Test(arguments: [
    (URLError.Code.notConnectedToInternet, RequestFailure.offline),
    (.cannotConnectToHost, .serverUnreachable),
  ])
  func tellsWhyNoAnswerCame(code: URLError.Code, expected: RequestFailure) async {
    let url = StubProtocol.url(answering: .failure(code))
    await #expect(throws: HouseholdError.request(expected)) {
      try await repository(at: url).householdID(of: userID)
    }
  }
}
