import Foundation

extension SupabaseConfig {
  /// The config built into the app from the xcconfig. A missing value is a build setup error.
  public static var mainBundle: SupabaseConfig {
    guard let config = SupabaseConfig(infoDictionary: Bundle.main.infoDictionary) else {
      fatalError(
        "SupabaseURL or SupabasePublishableKey missing from Info.plist: see apps/ios/Config")
    }
    return config
  }
}
