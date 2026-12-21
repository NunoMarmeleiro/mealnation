import APIClient
import Domain
import Foundation
import HTTPTypes
import OpenAPIRuntime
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
          memberships: [
            Membership(
              householdID: UUID(uuidString: "0b6c1f7e-2a3d-4e5f-8a9b-0c1d2e3f4a5b")!, role: .owner),
            Membership(
              householdID: UUID(uuidString: "9e8d7c6b-5a49-4382-8170-6f5e4d3c2b1a")!, role: .member),
          ]))
  }

  @Test func failsWithoutAValidToken() async {
    let repository = repository(
      status: .unauthorized, json: #"{"message": "Invalid JWT", "code": "INVALID_JWT"}"#)
    await #expect(throws: (any Error).self) { try await repository.signedInUser() }
  }

  @Test func failsOnAnIDThatIsNotAUUID() async {
    let repository = repository(
      status: .ok, json: #"{"profile": {"id": "nope", "name": "Ada"}, "households": []}"#)
    await #expect(throws: (any Error).self) { try await repository.signedInUser() }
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
