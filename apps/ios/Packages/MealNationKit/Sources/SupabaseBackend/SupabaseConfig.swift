import Foundation

/// Where the app finds Supabase. The app holds only these two public values; every other key is
/// a server secret (docs/architecture.md, Security).
public struct SupabaseConfig: Sendable, Equatable {
  public let url: URL
  public let publishableKey: String

  public init(url: URL, publishableKey: String) {
    self.url = url
    self.publishableKey = publishableKey
  }

  /// Reads `SupabaseURL` and `SupabasePublishableKey`, which project.yml fills from the xcconfig.
  public init?(infoDictionary: [String: Any]?) {
    guard let urlString = infoDictionary?["SupabaseURL"] as? String,
      let url = URL(string: urlString), url.host() != nil,
      let key = infoDictionary?["SupabasePublishableKey"] as? String, !key.isEmpty
    else { return nil }
    self.init(url: url, publishableKey: key)
  }
}
