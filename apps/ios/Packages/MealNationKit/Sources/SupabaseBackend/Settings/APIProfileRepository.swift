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
      throw ProfileError(requestFailure: error)
    }
    switch response {
    case .ok(let ok):
      guard let body = try? ok.body.json, let user = SignedInUser(body) else { throw .failed }
      return user
    case .unauthorized:
      throw .signedOut
    // The gateway answers these itself when `api` is down or silent.
    case .undocumented(statusCode: 503, _), .undocumented(statusCode: 504, _):
      throw .serverUnreachable
    case .notFound, .internalServerError, .undocumented:
      throw .failed
    }
  }
}

extension ProfileError {
  /// Why no response came. The generated client wraps the transport's error in a `ClientError`.
  fileprivate init(requestFailure error: any Error) {
    let cause = (error as? ClientError)?.underlyingError ?? error
    switch (cause as? URLError)?.code {
    case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff:
      self = .offline
    case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .timedOut,
      .networkConnectionLost:
      self = .serverUnreachable
    default:
      self = .failed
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
