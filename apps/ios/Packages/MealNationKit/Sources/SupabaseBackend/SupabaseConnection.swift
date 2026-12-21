import APIClient
import Foundation
import Supabase

/// The app's one connection to Supabase. The app shell creates it and passes it to everything in
/// this module that talks to Supabase, so all of it acts as the same signed-in user.
public struct SupabaseConnection: Sendable {
  /// Not public, so supabase-swift stays inside this package.
  package let client: SupabaseClient
  /// The `api` Edge Function, called with this connection's session token.
  package let api: Client

  /// Stores the session in the Keychain, so it survives app launches.
  public init(config: SupabaseConfig) {
    self.init(config: config, storage: AuthClient.Configuration.defaultLocalStorage)
  }

  package init(config: SupabaseConfig, storage: any AuthLocalStorage) {
    client = SupabaseClient(
      supabaseURL: config.url,
      supabaseKey: config.publishableKey,
      options: SupabaseClientOptions(
        auth: .init(storage: storage, emitLocalSessionAsInitialSession: true)))
    // `session` refreshes an expired access token first, and throws when nobody is signed in.
    api = Client(serverURL: config.url.appending(path: "functions/v1")) { [client] in
      try await client.auth.session.accessToken
    }
  }
}
