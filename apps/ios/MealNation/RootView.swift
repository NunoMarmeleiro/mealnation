import Domain
import SwiftUI

/// App shell. Stock comes first because the stock manager is the core of the product.
struct RootView: View {
  var body: some View {
    TabView {
      Tab("Stock", systemImage: "refrigerator") {
        NavigationStack {
          List(StockLocation.allCases, id: \.self) { location in
            Label(location.title, systemImage: location.systemImage)
          }
          .navigationTitle("Stock")
        }
      }
      Tab("Plan", systemImage: "calendar") {
        Placeholder(title: "Plan", systemImage: "calendar", milestone: "M5")
      }
      Tab("Shop", systemImage: "cart") {
        Placeholder(title: "Shop", systemImage: "cart", milestone: "M5")
      }
      Tab("Nutrition", systemImage: "chart.bar") {
        Placeholder(title: "Nutrition", systemImage: "chart.bar", milestone: "M7")
      }
      Tab("Settings", systemImage: "gearshape") {
        Placeholder(title: "Settings", systemImage: "gearshape", milestone: "M1")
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

#Preview {
  RootView()
}
