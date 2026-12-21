import Session
import Settings
import SupabaseBackend
import SwiftUI

@main
struct MealNationApp: App {
  @State private var session: SessionStore
  private let profiles: any ProfileRepository

  init() {
    let connection = SupabaseConnection(config: .mainBundle)
    _session = State(
      initialValue: SessionStore(client: SupabaseSessionClient(connection: connection)))
    profiles = APIProfileRepository(connection: connection)
  }

  var body: some Scene {
    WindowGroup {
      RootView(session: session, profiles: profiles)
    }
  }
}
