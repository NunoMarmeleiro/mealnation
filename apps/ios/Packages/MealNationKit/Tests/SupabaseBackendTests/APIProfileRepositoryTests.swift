import APIClient
import Domain
import Foundation
import HTTPTypes
import OpenAPIRuntime
import Settings
import SupabaseBackend
import Testing

/// Runs without Supabase: a canned transport answers `GET /api/me` as the contract says.
@Suite struct APIProfileRepositoryTests {
  private func repository(status: HTTPResponse.Status, json: String) -> APIProfileRepository {
    let api = Client(
      serverURL: URL(string: "http://127.0.0.1:54321/functions/v1")!, token: { "token" },
      transport: CannedTransport(status: status, json: json))
    return APIProfileRepository(api: api)
  }

  private let profileID = UUID(uuidString: "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f")!

  @Test func mapsTheResponseToTheSignedInUser() async throws {
    let repository = repository(
      status: .ok,
      json: """
        {"profile": {"id": "6f1d3a52-0c55-4d7e-9a8e-1d2b3c4d5e6f", "name": null},
         "households": [{"id": "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b", "role": "owner"},
                        {"id": "9e8d7c6b-5a49-4382-8170-6f5e4d3c2b1a", "role": "member"}]}
        """)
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

  @Test func isSignedOutWithoutAValidToken() async {
    let repository = repository(
      status: .unauthorized, json: #"{"message": "Invalid JWT", "code": "INVALID_JWT"}"#)
    await #expect(throws: ProfileError.signedOut) { try await repository.signedInUser() }
  }

  @Test(arguments: [
    (HTTPResponse.Status.notFound, #"{"message": "No profile", "code": "PROFILE_NOT_FOUND"}"#),
    (.internalServerError, #"{"message": "Failed", "code": "PROFILE_READ_FAILED"}"#),
    (.badGateway, "<html>bad gateway</html>"),
  ])
  func failsOnAnyOtherError(status: HTTPResponse.Status, json: String) async {
    let repository = repository(status: status, json: json)
    await #expect(throws: ProfileError.failed) { try await repository.signedInUser() }
  }

  @Test(arguments: [HTTPResponse.Status.serviceUnavailable, .gatewayTimeout])
  func isServerUnreachableWhenTheGatewayGetsNoAnswer(status: HTTPResponse.Status) async {
    let repository = repository(
      status: status, json: #"{"message": "name resolution failed"}"#)
    await #expect(throws: ProfileError.serverUnreachable) { try await repository.signedInUser() }
  }

  /// Nothing listens on port 9, so the real transport's connection is refused.
  @Test func isServerUnreachableWhenTheConnectionIsRefused() async {
    let repository = APIProfileRepository(
      api: Client(serverURL: URL(string: "http://127.0.0.1:9")!, token: { "token" }))
    await #expect(throws: ProfileError.serverUnreachable) { try await repository.signedInUser() }
  }

  @Test(arguments: [
    (URLError.Code.cannotConnectToHost, ProfileError.serverUnreachable),
    (.cannotFindHost, .serverUnreachable),
    (.dnsLookupFailed, .serverUnreachable),
    (.timedOut, .serverUnreachable),
    (.networkConnectionLost, .serverUnreachable),
    (.notConnectedToInternet, .offline),
    (.dataNotAllowed, .offline),
    (.internationalRoamingOff, .offline),
    (.secureConnectionFailed, .failed),
  ])
  func tellsWhyNoAnswerCame(code: URLError.Code, expected: ProfileError) async {
    let repository = APIProfileRepository(
      api: Client(
        serverURL: URL(string: "http://127.0.0.1:54321/functions/v1")!, token: { "token" },
        transport: FailingTransport(code: code)))
    await #expect(throws: expected) { try await repository.signedInUser() }
  }

  /// An expired session is refreshed before the request, so offline shows up there first.
  @Test func isOfflineWhenTheTokenRefreshIs() async {
    let repository = APIProfileRepository(
      api: Client(
        serverURL: URL(string: "http://127.0.0.1:54321/functions/v1")!,
        token: { throw URLError(.notConnectedToInternet) },
        transport: CannedTransport(status: .ok, json: "{}")))
    await #expect(throws: ProfileError.offline) { try await repository.signedInUser() }
  }

  @Test func failsOnAnIDThatIsNotAUUID() async {
    let repository = repository(
      status: .ok, json: #"{"profile": {"id": "nope", "name": "Ada"}, "households": []}"#)
    await #expect(throws: ProfileError.failed) { try await repository.signedInUser() }
  }
}

private struct FailingTransport: ClientTransport {
  let code: URLError.Code

  func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String)
    async throws -> (HTTPResponse, HTTPBody?)
  {
    throw URLError(code)
  }
}

private struct CannedTransport: ClientTransport {
  let status: HTTPResponse.Status
  let json: String

  func send(_ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String)
    async throws -> (HTTPResponse, HTTPBody?)
  {
    var headers = HTTPFields()
    headers[.contentType] = "application/json"
    return (HTTPResponse(status: status, headerFields: headers), HTTPBody(json))
  }
}
