import SwiftUI

/// The Plan tab: the household's meals as blocks on an hour grid, three days at a time
/// (docs/features/F05-weekly-meal-prep-calendar.md, Layout).
public struct CalendarView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var viewModel: CalendarViewModel
  @State private var newMeal: NewMeal?

  public init(repository: any WeekPlanRepository, householdID: @escaping CurrentHouseholdID) {
    _viewModel = State(
      initialValue: CalendarViewModel(repository: repository, householdID: householdID))
  }

  public var body: some View {
    HourGrid(viewModel: viewModel) { newMeal = NewMeal(eatsAt: $0) }
      .safeAreaInset(edge: .bottom, spacing: 0) {
        if let message = viewModel.errorMessage { failure(message) }
      }
      .navigationTitle(title)
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .navigation) {
          Button("Today") { viewModel.showToday() }
        }
      }
      .task(id: viewModel.leadingDay) { await viewModel.load() }
      .task { await followClock() }
      .onChange(of: scenePhase) { old, _ in
        guard old == .background else { return }
        viewModel.updateNow()
        reload()
      }
      // Also after Cancel: a save whose response was lost may have worked.
      .sheet(item: $newMeal, onDismiss: reload) { meal in
        AddMealView(eatsAt: meal.eatsAt, days: viewModel.days, save: viewModel.save)
      }
  }

  private var title: String {
    let month = Date.FormatStyle.dateTime.month(.wide)
    let isThisYear =
      viewModel.leadingDay.formatted(.dateTime.year()) == viewModel.now.formatted(.dateTime.year())
    return viewModel.leadingDay.formatted(isThisYear ? month : month.year())
  }

  private func failure(_ message: String) -> some View {
    HStack {
      Text(message).foregroundStyle(.red)
      Spacer()
      Button("Try again", action: reload)
    }
    .font(.footnote)
    .padding()
    .background(.bar)
  }

  private func reload() {
    Task { await viewModel.load() }
  }

  /// Wakes at each new minute, until the view disappears.
  private func followClock() async {
    while !Task.isCancelled {
      viewModel.updateNow()
      let second = Date.now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60)
      try? await Task.sleep(for: .seconds(60 - second))
    }
  }
}

/// The slot the user tapped. Each tap opens a new form, even in the same slot.
private struct NewMeal: Identifiable {
  let id = UUID()
  let eatsAt: WallClockTime
}
