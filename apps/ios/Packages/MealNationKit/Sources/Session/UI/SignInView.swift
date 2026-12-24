import SwiftUI

/// Email, then the 6-digit code from the email (ADR-0014).
public struct SignInView: View {
  @State private var viewModel: SignInViewModel

  public init(session: SessionStore) {
    _viewModel = State(initialValue: SignInViewModel(session: session))
  }

  public var body: some View {
    NavigationStack {
      Form {
        if let notice = viewModel.notice {
          Section { Text(notice) }
        }
        switch viewModel.step {
        case .email:
          Section {
            TextField("Email", text: $viewModel.email)
              .textContentType(.emailAddress)
              #if os(iOS)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
              #endif
              .autocorrectionDisabled()
              .onSubmit { Task { await viewModel.sendCode() } }
          } footer: {
            Text("We'll email you a 6-digit code. No password needed.")
          }
          Section {
            Button("Send code") { Task { await viewModel.sendCode() } }
              .disabled(!viewModel.canSendCode)
          }
        case .code:
          Section {
            TextField("6-digit code", text: $viewModel.code)
              .textContentType(.oneTimeCode)
              #if os(iOS)
                .keyboardType(.numberPad)
              #endif
          } footer: {
            Text("Sent to \(viewModel.email). It expires in an hour.")
          }
          Section {
            Button("Sign in") { Task { await viewModel.verify() } }
              .disabled(!viewModel.canVerify)
            Button("Use another email or resend", role: .cancel) { viewModel.changeEmail() }
          }
        }
        if let message = viewModel.errorMessage {
          Section { Text(message).foregroundStyle(.red) }
        }
      }
      .disabled(viewModel.isWorking)
      .navigationTitle("Sign in")
    }
  }
}
