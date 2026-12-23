import Domain
import Session
import Settings
import SwiftUI

/// App shell: sign-in until there is a session, then the tabs.
struct RootView: View {
  let session: SessionStore
  let profiles: any ProfileRepository

  var body: some View {
    Group {
      switch session.state {
      case .restoring:
        ProgressView()
      case .signedOut:
        SignInView(session: session)
      case .signedIn:
        Tabs(session: session, profiles: profiles)
      }
    }
    .task { await session.follow() }
  }
}

/// Plan comes first because the weekly meal-prep calendar is the core of the product; stock is the
/// second pillar (ADR-0015).
private struct Tabs: View {
  let session: SessionStore
  let profiles: any ProfileRepository

  var body: some View {
    TabView {
      Tab("Plan", systemImage: "calendar") {
        NavigationStack {
          WeekPlaceholder()
            .navigationTitle("This week")
        }
      }
      Tab("Stock", systemImage: "refrigerator") {
        NavigationStack {
          List(StockLocation.allCases, id: \.self) { location in
            Label(location.title, systemImage: location.systemImage)
          }
          .navigationTitle("Stock")
        }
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
}

/// The days of the current week, until the M1 calendar shows prep sessions and planned meals.
private struct WeekPlaceholder: View {
  private let days: [Date] = {
    let calendar = Calendar.current
    guard let week = calendar.dateInterval(of: .weekOfYear, for: .now) else { return [] }
    return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
  }()

  var body: some View {
    List(days, id: \.self) { day in
      VStack(alignment: .leading, spacing: 4) {
        Text(day, format: .dateTime.weekday(.wide).day().month())
          .font(.headline)
        Text("Prep sessions and meals coming in M1")
          .font(.subheadline)
          .foregroundStyle(.secondary)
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
