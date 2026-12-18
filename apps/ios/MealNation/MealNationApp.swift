import Session
import SupabaseBackend
import SwiftUI

@main
struct MealNationApp: App {
  @State private var session: SessionStore

  init() {
    let connection = SupabaseConnection(config: .mainBundle)
    _session = State(
      initialValue: SessionStore(client: SupabaseSessionClient(connection: connection)))
  }

  var body: some Scene {
    WindowGroup {
      RootView(session: session)
    }
  }
}
