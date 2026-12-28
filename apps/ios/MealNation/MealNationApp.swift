import Households
import PlanFeature
import Session
import Settings
import SupabaseBackend
import SwiftUI

@main
struct MealNationApp: App {
  @State private var session: SessionStore
  private let households: HouseholdStore
  private let weekPlan: any WeekPlanRepository
  private let profiles: any ProfileRepository

  init() {
    let connection = SupabaseConnection(config: .mainBundle)
    _session = State(
      initialValue: SessionStore(client: SupabaseSessionClient(connection: connection)))
    households = HouseholdStore(
      repository: SupabaseHouseholdRepository(connection: connection))
    weekPlan = SupabaseWeekPlanRepository(connection: connection)
    profiles = APIProfileRepository(connection: connection)
  }

  var body: some Scene {
    WindowGroup {
      RootView(
        session: session, households: households, weekPlan: weekPlan, profiles: profiles)
    }
  }
}
