import Supabase

/// The app's one connection to Supabase. The app shell creates it and passes it to everything in
/// this module that talks to Supabase, so all of it acts as the same signed-in user.
public struct SupabaseConnection: Sendable {
  /// Not public, so supabase-swift stays inside this package.
  package let client: SupabaseClient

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
  }
}
