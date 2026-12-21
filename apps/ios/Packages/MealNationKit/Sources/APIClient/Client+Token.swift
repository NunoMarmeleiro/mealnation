import Foundation
import OpenAPIRuntime
import OpenAPIURLSession

extension Client {
  /// A client for the `api` Edge Function at `serverURL` (`<Supabase URL>/functions/v1`) that sends
  /// the token `token` returns with every request.
  public init(
    serverURL: URL, token: @escaping @Sendable () async throws -> String?,
    transport: any ClientTransport = URLSessionTransport()
  ) {
    self.init(
      serverURL: serverURL, transport: transport, middlewares: [BearerTokenMiddleware(token: token)]
    )
  }
}
