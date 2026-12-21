import Foundation
import HTTPTypes
import OpenAPIRuntime

/// Sends the signed-in user's access token: the generated client ignores the contract's `bearerAuth`.
/// The caller supplies the token, so this module knows nothing of Supabase (ADR-0018).
public struct BearerTokenMiddleware: ClientMiddleware {
  private let token: @Sendable () async throws -> String?

  /// `token` returns nil when nobody is signed in; the request then goes without the header.
  public init(token: @escaping @Sendable () async throws -> String?) {
    self.token = token
  }

  public func intercept(
    _ request: HTTPRequest, body: HTTPBody?, baseURL: URL, operationID: String,
    next: @Sendable (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
  ) async throws -> (HTTPResponse, HTTPBody?) {
    var request = request
    if let token = try await token() {
      request.headerFields[.authorization] = "Bearer \(token)"
    }
    return try await next(request, body, baseURL)
  }
}
