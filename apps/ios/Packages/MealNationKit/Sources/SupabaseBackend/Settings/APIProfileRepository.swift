import APIClient
import Domain
import Foundation
import Settings

/// `ProfileRepository` on `GET /api/me`. Generated types stop here (ADR-0018).
public struct APIProfileRepository: ProfileRepository {
  /// A response the contract allows but the app has no words for yet, such as 401.
  struct UnexpectedResponse: Error {
    let statusCode: Int
  }

  /// An ID in the response that is not a UUID, which the contract promises it is.
  struct InvalidID: Error {
    let value: String
  }

  private let api: Client

  public init(connection: SupabaseConnection) {
    self.init(api: connection.api)
  }

  package init(api: Client) {
    self.api = api
  }

  public func signedInUser() async throws -> SignedInUser {
    switch try await api.getMe() {
    case .ok(let ok):
      return try SignedInUser(try ok.body.json)
    case .unauthorized:
      throw UnexpectedResponse(statusCode: 401)
    case .undocumented(let statusCode, _):
      throw UnexpectedResponse(statusCode: statusCode)
    }
  }
}

extension SignedInUser {
  fileprivate init(_ response: Components.Schemas.MeResponse) throws {
    self.init(
      profile: Profile(id: try uuid(response.profile.id), name: response.profile.name),
      memberships: try response.households.map {
        Membership(householdID: try uuid($0.id), role: HouseholdRole($0.role))
      })
  }
}

extension HouseholdRole {
  fileprivate init(_ role: Components.Schemas.MeResponse.HouseholdsPayloadPayload.RolePayload) {
    switch role {
    case .owner: self = .owner
    case .member: self = .member
    }
  }
}

private func uuid(_ value: String) throws -> UUID {
  guard let id = UUID(uuidString: value) else { throw APIProfileRepository.InvalidID(value: value) }
  return id
}
