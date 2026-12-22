import Foundation
import Session
import Testing

@MainActor @Suite struct SignInViewModelTests {
  let client = FakeSessionClient()
  let session: SessionStore
  let model: SignInViewModel

  init() async {
    session = SessionStore(client: client)
    await session.restore()
    model = SignInViewModel(session: session)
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
    (SessionError.offline, "Couldn't send the code. Check your connection, then try again."),
    (.serverUnreachable, "Couldn't reach the server. Try again in a few minutes."),
    (.wrongCode, "Couldn't send the code. Check the email, then try again in a few minutes."),
    (.failed, "Couldn't send the code. Check the email, then try again in a few minutes."),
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
    (.offline, "Couldn't sign you in. Check your connection, then try again."),
    (.serverUnreachable, "Couldn't reach the server. Try again in a few minutes."),
    (.failed, "Couldn't sign you in. Try again in a few minutes."),
  ])
  func saysWhyVerifyingFailed(error: SessionError, message: String) async {
    model.email = "ana@example.com"
    await model.sendCode()
    await client.fail(with: error)
    model.code = "123456"
    await model.verify()
    #expect(session.state == .signedOut)
    #expect(model.errorMessage == message)
  }

  @Test func theRightCodeSignsIn() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "123456"
    #expect(model.canVerify)
    await model.verify()
    #expect(session.state == .signedIn(userID: client.userID))
    #expect(model.errorMessage == nil)
  }

  @Test func aWrongCodeKeepsTheUserSignedOut() async {
    model.email = "ana@example.com"
    await model.sendCode()
    model.code = "000000"
    await model.verify()
    #expect(session.state == .signedOut)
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
