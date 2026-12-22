import APIClient
import Domain
import Foundation
import OpenAPIRuntime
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

  /// A 401 means signed out (ADR-0018: known errors to the feature's error, the rest to `.failed`).
  public func signedInUser() async throws(ProfileError) -> SignedInUser {
    let response: Operations.GetMe.Output
    do {
      response = try await api.getMe()
    } catch {
      // The generated client wraps the transport's error in a `ClientError`.
      throw ProfileError(RequestFailure((error as? ClientError)?.underlyingError ?? error))
    }
    switch response {
    case .ok(let ok):
      guard let body = try? ok.body.json, let user = SignedInUser(body) else { throw .failed }
      return user
    case .unauthorized:
      throw .signedOut
    case .undocumented(let statusCode, _):
      throw ProfileError(RequestFailure(statusCode: statusCode))
    case .notFound, .internalServerError:
      throw .failed
    }
  }
}

extension ProfileError {
  fileprivate init(_ failure: RequestFailure) {
    switch failure {
    case .offline: self = .offline
    case .serverUnreachable: self = .serverUnreachable
    case .other: self = .failed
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
