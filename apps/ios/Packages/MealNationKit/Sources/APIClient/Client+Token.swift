import Foundation
import OpenAPIRuntime
import OpenAPIURLSession

extension Client {
  /// A client for the `api` Edge Function at `serverURL` (`<Supabase URL>/functions/v1`) that sends
  /// the token `token` returns with every request, through `session`.
  public init(
    serverURL: URL, token: @escaping @Sendable () async throws -> String?,
    session: URLSession
  ) {
    self.init(
      serverURL: serverURL, transport: URLSessionTransport(configuration: .init(session: session)),
      middlewares: [BearerTokenMiddleware(token: token)])
  }
}
