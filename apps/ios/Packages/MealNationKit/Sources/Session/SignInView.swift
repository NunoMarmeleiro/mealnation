import SwiftUI

/// Email, then the 6-digit code from the email (ADR-0014).
public struct SignInView: View {
  @State private var model: SignInModel

  public init(session: SessionStore) {
    _model = State(initialValue: SignInModel(session: session))
  }

  public var body: some View {
    NavigationStack {
      Form {
        switch model.step {
        case .email:
          Section {
            TextField("Email", text: $model.email)
              .textContentType(.emailAddress)
              #if os(iOS)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
              #endif
              .autocorrectionDisabled()
              .onSubmit { Task { await model.sendCode() } }
          } footer: {
            Text("We'll email you a 6-digit code. No password needed.")
          }
          Section {
            Button("Send code") { Task { await model.sendCode() } }
              .disabled(!model.canSendCode)
          }
        case .code:
          Section {
            TextField("6-digit code", text: $model.code)
              .textContentType(.oneTimeCode)
              #if os(iOS)
                .keyboardType(.numberPad)
              #endif
          } footer: {
            Text("Sent to \(model.email). It expires in an hour.")
          }
          Section {
            Button("Sign in") { Task { await model.verify() } }
              .disabled(!model.canVerify)
            Button("Use another email or resend", role: .cancel) { model.changeEmail() }
          }
        }
        if let message = model.errorMessage {
          Section { Text(message).foregroundStyle(.red) }
        }
      }
      .disabled(model.isWorking)
      .navigationTitle("Sign in")
    }
  }
}

/// Ends the session on this device and returns to sign-in.
public struct SignOutButton: View {
  let session: SessionStore

  public init(session: SessionStore) {
    self.session = session
  }

  public var body: some View {
    Button("Sign out", role: .destructive) { Task { await session.signOut() } }
  }
}
