import Common
import Foundation
import Settings
import SupabaseBackend
import Testing

/// Runs without Supabase: a stub answers `GET /api/me` as the contract says.
@Suite struct APIProfileRepositoryTests {
  private func repository(answering answer: StubProtocol.Answer) -> APIProfileRepository {
    APIProfileRepository(
      connection: SupabaseConnection(
        config: SupabaseConfig(
          url: StubProtocol.url(answering: answer), publishableKey: "sb_publishable_stub"),
        storage: InMemoryAuthStorage(), session: StubProtocol.session))
  }

  private let profileID = UUID(uuidString: "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f")!

  @Test func mapsTheResponseToTheSignedInUser() async throws {
    let repository = repository(
      answering: .response(
        status: 200,
        json: """
          {"profile": {"id": "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f", "name": null},
           "households": [{"id": "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b", "role": "owner"},
                          {"id": "9e8d7c6b-5a49-4382-8170-6f5e4d3c2b1a", "role": "member"}]}
          """))
    let user = try await repository.signedInUser()
    #expect(
      user
        == SignedInUser(
          profile: Profile(id: profileID, name: nil),
          households: [
            Member(
              householdID: UUID(uuidString: "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b")!, role: .owner),
            Member(
              householdID: UUID(uuidString: "9e8d7c6b-5a49-4382-8170-6f5e4d3c2b1a")!, role: .member),
          ]))
  }

  @Test(arguments: [
    (401, #"{"message": "Invalid JWT", "code": "INVALID_JWT"}"#),
    (404, #"{"message": "No profile", "code": "PROFILE_NOT_FOUND"}"#),
    (500, #"{"message": "Failed", "code": "PROFILE_READ_FAILED"}"#),
    (502, "<html>bad gateway</html>"),
  ])
  func failsOnAnyOtherError(status: Int, json: String) async {
    let repository = repository(answering: .response(status: status, json: json))
    await #expect(throws: ProfileError.request(.failed)) { try await repository.signedInUser() }
  }

  @Test(arguments: [503, 504])
  func isServerUnreachableWhenTheGatewayGetsNoAnswer(status: Int) async {
    let repository = repository(
      answering: .response(status: status, json: #"{"message": "name resolution failed"}"#))
    await #expect(throws: ProfileError.request(.serverUnreachable)) {
      try await repository.signedInUser()
    }
  }

  /// Nothing listens on port 9, so the real transport's connection is refused.
  @Test func isServerUnreachableWhenTheConnectionIsRefused() async {
    let repository = APIProfileRepository(
      connection: SupabaseConnection(
        config: SupabaseConfig(
          url: URL(string: "http://127.0.0.1:9")!, publishableKey: "sb_publishable_stub"),
        storage: InMemoryAuthStorage()))
    await #expect(throws: ProfileError.request(.serverUnreachable)) {
      try await repository.signedInUser()
    }
  }

  @Test(arguments: [
    (URLError.Code.cannotConnectToHost, RequestFailure.serverUnreachable),
    (.cannotFindHost, .serverUnreachable),
    (.dnsLookupFailed, .serverUnreachable),
    (.timedOut, .serverUnreachable),
    (.networkConnectionLost, .serverUnreachable),
    (.notConnectedToInternet, .offline),
    (.dataNotAllowed, .offline),
    (.internationalRoamingOff, .offline),
    (.secureConnectionFailed, .failed),
  ])
  func tellsWhyNoAnswerCame(code: URLError.Code, expected: RequestFailure) async {
    let repository = repository(answering: .failure(code))
    await #expect(throws: ProfileError.request(expected)) { try await repository.signedInUser() }
  }

  /// An expired session is refreshed before the request, so offline shows up there first.
  @Test func isOfflineWhenTheTokenRefreshIs() async throws {
    let url = StubProtocol.url(
      answering: .response(status: 500, json: "{}"), auth: .failure(.notConnectedToInternet))
    let repository = APIProfileRepository(
      connection: SupabaseConnection(
        config: SupabaseConfig(url: url, publishableKey: "sb_publishable_stub"),
        storage: try expiredSession(of: UUID(), at: url), session: StubProtocol.session))
    await #expect(throws: ProfileError.request(.offline)) { try await repository.signedInUser() }
  }

  @Test func failsOnAnIDThatIsNotAUUID() async {
    let repository = repository(
      answering: .response(
        status: 200, json: #"{"profile": {"id": "nope", "name": "Ada"}, "households": []}"#))
    await #expect(throws: ProfileError.request(.failed)) { try await repository.signedInUser() }
  }
}
