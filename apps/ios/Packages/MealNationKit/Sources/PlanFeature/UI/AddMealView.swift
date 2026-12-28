import SwiftUI

/// Adds a meal from a name, a day and a time.
struct AddMealView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var viewModel: AddMealViewModel
  @FocusState private var isNaming: Bool
  private let days: CalendarDays

  init(eatsAt: WallClockTime, days: CalendarDays, save: @escaping SaveMeal) {
    _viewModel = State(initialValue: AddMealViewModel(eatsAt: eatsAt, save: save))
    self.days = days
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Name", text: $viewModel.name)
            .focused($isNaming)
            .onSubmit { Task { await viewModel.save() } }
        }
        Section {
          DatePicker("Day", selection: eatsAt, in: pickerRange, displayedComponents: .date)
          DatePicker("Time", selection: eatsAt, displayedComponents: .hourAndMinute)
        }
        // The pickers show `gmtDate`, which is in GMT wherever the phone is.
        .environment(\.timeZone, .gmt)
        .environment(\.calendar, calendar)
        if let message = viewModel.errorMessage {
          Section { Text(message).foregroundStyle(.red) }
        }
      }
      .disabled(viewModel.isSaving)
      .navigationTitle("New meal")
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel", role: .cancel) { dismiss() }.disabled(viewModel.isSaving)
        }
        ToolbarItem(placement: .confirmationAction) {
          if viewModel.isSaving {
            ProgressView()
          } else {
            Button("Add") { Task { await viewModel.save() } }.disabled(!viewModel.canSave)
          }
        }
      }
    }
    .presentationDetents([.medium, .large])
    .interactiveDismissDisabled(viewModel.isSaving)
    .onAppear { isNaming = true }
    .onChange(of: viewModel.isSaved) { dismiss() }
  }

  private var eatsAt: Binding<Date> {
    Binding {
      viewModel.eatsAt.gmtDate
    } set: {
      viewModel.eatsAt = WallClockTime(gmtDate: $0)
    }
  }

  private var pickerRange: ClosedRange<Date> {
    days.all.lowerBound
      .gmtDate...days.all.upperBound.adding(days: 1).gmtDate
      .addingTimeInterval(-1)
  }

  private var calendar: Calendar {
    var calendar = Calendar.autoupdatingCurrent
    calendar.timeZone = .gmt
    return calendar
  }
}
