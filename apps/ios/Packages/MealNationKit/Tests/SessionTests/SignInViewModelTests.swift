import Foundation
import Session
import Testing

@MainActor @Suite struct SignInViewModelTests {
  let client = FakeSessionClient()
  let session: SessionStore
  let model: SignInViewModel

  init() async {
    let session = SessionStore(client: client)
    Task { await session.follow() }
    await session.wait(for: .signedOut(sessionEnded: false))
    self.session = session
    model = SignInViewModel(session: session)
  }

  private func signIn() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "123456"
    await model.verify()
    await session.wait(for: .signedIn(userID: client.userID))
  }

  @Test func saysNothingExtraAfterTheUserSignsOut() async {
    await signIn()
    await session.signOut()
    await session.wait(for: .signedOut(sessionEnded: false))
    #expect(session.state == .signedOut(sessionEnded: false))
    #expect(model.notice == nil)
  }

  @Test func explainsASessionThatEndedUntilTheUserSignsIn() async {
    await signIn()
    await client.endSession()
    await session.wait(for: .signedOut(sessionEnded: true))
    #expect(model.notice == "You've been signed out. Sign in again to continue.")
    await signIn()
    #expect(model.notice == nil)
  }

  @Test func startsAtTheEmailStep() {
    #expect(model.step == .email)
    #expect(!model.canSendCode)
  }

  @Test func sendsTheCodeToTheTrimmedLowercasedEmail() async {
    model.email = "  Ana@Example.com "
    #expect(model.canSendCode)
    await model.sendCode()
    #expect(await client.codesSentTo == ["ana@example.com"])
    #expect(model.step == .code)
  }

  @Test func doesNotSendACodeToSomethingThatIsNotAnEmail() async {
    model.email = "ana"
    #expect(!model.canSendCode)
    await model.sendCode()
    #expect(await client.codesSentTo.isEmpty)
    #expect(model.step == .email)
  }

  @Test(arguments: [
    (
      SessionError.request(.offline),
      "Couldn't send the code. Check your connection, then try again."
    ),
    (.request(.serverUnreachable), "Couldn't reach the server. Try again in a few minutes."),
    (.wrongCode, "Couldn't send the code. Check the email, then try again in a few minutes."),
    (
      .request(.failed),
      "Couldn't send the code. Check the email, then try again in a few minutes."
    ),
  ])
  func staysAtTheEmailStepAndSaysWhySendingFailed(error: SessionError, message: String) async {
    await client.fail(with: error)
    model.email = "ana@example.com"
    await model.sendCode()
    #expect(model.step == .email)
    #expect(model.errorMessage == message)
  }

  @Test(arguments: [
    (SessionError.wrongCode, "That code didn't work. Check it, or ask for a new one."),
    (.request(.offline), "Couldn't sign you in. Check your connection, then try again."),
    (.request(.serverUnreachable), "Couldn't reach the server. Try again in a few minutes."),
    (.request(.failed), "Couldn't sign you in. Try again in a few minutes."),
  ])
  func saysWhyVerifyingFailed(error: SessionError, message: String) async {
    model.email = "ana@example.com"
    await model.sendCode()
    await client.fail(with: error)
    model.code = "123456"
    await model.verify()
    #expect(session.state == .signedOut(sessionEnded: false))
    #expect(model.errorMessage == message)
  }

  @Test func theRightCodeSignsIn() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "123456"
    #expect(model.canVerify)
    await model.verify()
    await session.wait(for: .signedIn(userID: client.userID))
    #expect(session.state == .signedIn(userID: client.userID))
    #expect(model.errorMessage == nil)
  }

  @Test func aWrongCodeKeepsTheUserSignedOut() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "000000"
    await model.verify()
    #expect(session.state == .signedOut(sessionEnded: false))
    #expect(model.step == .code)
    #expect(model.errorMessage != nil)
  }

  @Test(arguments: ["12345", "1234567", "12a456", ""])
  func onlySixDigitsCanBeVerified(code: String) async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = code
    #expect(!model.canVerify)
  }

  @Test func changingTheEmailGoesBackAndClearsTheCode() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "12"
    model.changeEmail()
    #expect(model.step == .email)
    #expect(model.code.isEmpty)
  }
}
