import Households
import PlanFeature
import Session
import Settings
import SwiftUI

/// App shell: sign-in until there is a session, then the tabs.
struct RootView: View {
  let session: SessionStore
  let households: HouseholdStore
  let weekPlan: any WeekPlanRepository
  let profiles: any ProfileRepository

  var body: some View {
    Group {
      switch session.state {
      case .restoring:
        ProgressView()
      case .signedOut:
        SignInView(session: session)
      case .signedIn(let userID):
        Tabs(
          userID: userID, session: session, households: households, weekPlan: weekPlan,
          profiles: profiles
        )
        // Another user starts with new screens, never with what the last one saw.
        .id(userID)
      }
    }
    .task { await session.follow() }
  }
}

/// Plan comes first, so the app opens on the calendar, the core of the product (ADR-0021).
private struct Tabs: View {
  let userID: UUID
  let session: SessionStore
  let households: HouseholdStore
  let weekPlan: any WeekPlanRepository
  let profiles: any ProfileRepository

  var body: some View {
    TabView {
      Tab("Plan", systemImage: "calendar") {
        NavigationStack {
          CalendarView(repository: weekPlan, householdID: householdID)
        }
      }
      Tab("Stock", systemImage: "refrigerator") {
        Placeholder(title: "Stock", systemImage: "refrigerator", milestone: "M4")
      }
      Tab("Shop", systemImage: "cart") {
        Placeholder(title: "Shop", systemImage: "cart", milestone: "M6")
      }
      Tab("Nutrition", systemImage: "chart.bar") {
        Placeholder(title: "Nutrition", systemImage: "chart.bar", milestone: "M8")
      }
      Tab("Settings", systemImage: "gearshape") {
        NavigationStack {
          SettingsView(repository: profiles) {
            Section { SignOutButton(session: session) }
          }
        }
      }
    }
  }

  /// Connects the calendar to the household, since features don't import each other (ADR-0018).
  private func householdID() async throws(WeekPlanError) -> UUID {
    do throws(HouseholdError) {
      return try await households.householdID(of: userID)
    } catch {
      switch error {
      case .request(let failure): throw .request(failure)
      }
    }
  }
}

private struct Placeholder: View {
  let title: String
  let systemImage: String
  let milestone: String

  var body: some View {
    ContentUnavailableView(
      title, systemImage: systemImage, description: Text("Coming in \(milestone)"))
  }
}
