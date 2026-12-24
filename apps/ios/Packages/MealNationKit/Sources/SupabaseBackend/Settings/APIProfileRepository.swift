import APIClient
import Common
import Foundation
import Settings

/// `ProfileRepository` on `GET /api/me`. Generated types stop here (ADR-0018).
public struct APIProfileRepository: ProfileRepository {
  private let api: Client

  public init(connection: SupabaseConnection) {
    self.init(api: connection.api)
  }

  package init(api: Client) {
    self.api = api
  }

  /// A 401 is an ordinary failure: a session that ended is Session's to handle (ADR-0018).
  public func signedInUser() async throws(ProfileError) -> SignedInUser {
    let response: Operations.GetMe.Output
    do {
      response = try await api.getMe()
    } catch {
      throw .request(RequestFailure(error))
    }
    switch response {
    case .ok(let ok):
      guard let body = try? ok.body.json, let user = SignedInUser(body) else {
        throw .request(.failed)
      }
      return user
    case .undocumented(let statusCode, _):
      throw .request(RequestFailure(statusCode: statusCode))
    case .unauthorized, .notFound, .internalServerError:
      throw .request(.failed)
    }
  }
}

extension SignedInUser {
  /// Nil when an ID is not a UUID, which the contract promises it is.
  fileprivate init?(_ response: Components.Schemas.MeResponse) {
    guard let profileID = UUID(uuidString: response.profile.id) else { return nil }
    var households: [Member] = []
    for household in response.households {
      guard let id = UUID(uuidString: household.id) else { return nil }
      households.append(Member(householdID: id, role: HouseholdRole(household.role)))
    }
    self.init(profile: Profile(id: profileID, name: response.profile.name), households: households)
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
