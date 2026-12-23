import Foundation
import Observation

/// The two-step sign-in: type an email, then the 6-digit code emailed to it (ADR-0014).
@MainActor @Observable
public final class SignInViewModel {
  public enum Step: Equatable, Sendable {
    case email
    case code
  }

  public var email = ""
  public var code = ""
  public private(set) var step: Step = .email
  public private(set) var isWorking = false
  public private(set) var errorMessage: String?

  private static let serverUnreachable = "Couldn't reach the server. Try again in a few minutes."

  private let session: SessionStore
  /// The email the code went to, so editing the field afterwards cannot change it.
  private var codeSentTo: String?

  public init(session: SessionStore) {
    self.session = session
  }

  /// Why sign-in is showing, when the user didn't sign out.
  public var notice: String? {
    guard session.state == .signedOut(sessionEnded: true) else { return nil }
    return "You've been signed out. Sign in again to continue."
  }

  private var normalizedEmail: String {
    email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
  }

  public var canSendCode: Bool {
    !isWorking && normalizedEmail.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) != nil
  }

  public var canVerify: Bool {
    !isWorking && codeSentTo != nil && code.wholeMatch(of: /[0-9]{6}/) != nil
  }

  public func sendCode() async {
    guard canSendCode else { return }
    let email = normalizedEmail
    isWorking = true
    defer { isWorking = false }
    do throws(SessionError) {
      try await session.sendCode(to: email)
      codeSentTo = email
      errorMessage = nil
      step = .code
    } catch {
      switch error {
      case .offline:
        errorMessage = "Couldn't send the code. Check your connection, then try again."
      case .serverUnreachable:
        errorMessage = Self.serverUnreachable
      case .wrongCode, .failed:
        errorMessage = "Couldn't send the code. Check the email, then try again in a few minutes."
      }
    }
  }

  public func verify() async {
    guard canVerify, let email = codeSentTo else { return }
    isWorking = true
    defer { isWorking = false }
    do throws(SessionError) {
      try await session.verify(email: email, code: code)
      errorMessage = nil
    } catch {
      switch error {
      case .wrongCode:
        errorMessage = "That code didn't work. Check it, or ask for a new one."
      case .offline:
        errorMessage = "Couldn't sign you in. Check your connection, then try again."
      case .serverUnreachable:
        errorMessage = Self.serverUnreachable
      case .failed:
        errorMessage = "Couldn't sign you in. Try again in a few minutes."
      }
    }
  }

  /// Goes back to the email step, for a typo or to ask for a new code.
  public func changeEmail() {
    code = ""
    codeSentTo = nil
    errorMessage = nil
    step = .email
  }
}
