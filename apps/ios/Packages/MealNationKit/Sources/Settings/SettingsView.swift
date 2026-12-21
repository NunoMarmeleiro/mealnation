import Domain
import SwiftUI

/// The Settings tab. `footer` holds what other features add, such as sign-out, since features
/// never import each other (ADR-0018).
public struct SettingsView<Footer: View>: View {
  @State private var viewModel: ProfileViewModel
  private let footer: Footer

  public init(repository: any ProfileRepository, @ViewBuilder footer: () -> Footer) {
    _viewModel = State(initialValue: ProfileViewModel(repository: repository))
    self.footer = footer()
  }

  public var body: some View {
    List {
      Section("Profile") {
        LabeledContent("Name", value: viewModel.displayName)
      }
      if let memberships = viewModel.user?.memberships {
        Section("Households") {
          ForEach(memberships, id: \.householdID) { membership in
            LabeledContent("Household", value: membership.role.title)
          }
        }
      }
      if let message = viewModel.errorMessage {
        Section { Text(message).foregroundStyle(.red) }
      }
      footer
    }
    .navigationTitle("Settings")
    .task { await viewModel.load() }
    .refreshable { await viewModel.load() }
  }
}

extension HouseholdRole {
  fileprivate var title: String {
    switch self {
    case .owner: "Owner"
    case .member: "Member"
    }
  }
}
