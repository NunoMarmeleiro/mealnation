import APIClient
import Foundation
import HTTPTypes
import OpenAPIRuntime
import Testing

@Suite struct BearerTokenMiddlewareTests {
  /// Runs the middleware and returns the request it passed on.
  private func forwardedRequest(token: String?) async throws -> HTTPRequest {
    let middleware = BearerTokenMiddleware { token }
    let request = HTTPRequest(
      method: .get, scheme: "https", authority: "example.com", path: "/api/me")
    let forwarded = Forwarded()
    _ = try await middleware.intercept(
      request, body: nil, baseURL: URL(string: "https://example.com")!, operationID: "getMe"
    ) { request, _, _ in
      await forwarded.set(request)
      return (HTTPResponse(status: .ok), nil)
    }
    return try #require(await forwarded.request)
  }

  @Test func attachesTheSessionToken() async throws {
    let request = try await forwardedRequest(token: "abc.def")
    #expect(request.headerFields[.authorization] == "Bearer abc.def")
  }

  @Test func sendsNoHeaderWithoutASession() async throws {
    let request = try await forwardedRequest(token: nil)
    #expect(request.headerFields[.authorization] == nil)
  }
}

private actor Forwarded {
  var request: HTTPRequest?
  func set(_ request: HTTPRequest) { self.request = request }
}
