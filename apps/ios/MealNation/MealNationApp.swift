import Session
import SupabaseBackend
import SwiftUI

@main
struct MealNationApp: App {
  @State private var session = SessionStore(
    client: SupabaseSessionClient(config: .mainBundle))

  var body: some Scene {
    WindowGroup {
      RootView(session: session)
    }
  }
}
