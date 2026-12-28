import Foundation
import Session
import SupabaseBackend
import Testing

/// How supabase-swift's errors become `SessionError`. Runs without Supabase: a stub answers.
@Suite struct SupabaseSessionClientTests {
  private func client(answering answer: StubProtocol.Answer) -> SupabaseSessionClient {
    SupabaseSessionClient(
      connection: SupabaseConnection(
        config: SupabaseConfig(
          url: StubProtocol.url(answering: answer), publishableKey: "sb_publishable_stub"),
        storage: InMemoryAuthStorage(), session: StubProtocol.session))
  }

  /// Supabase Auth gives a wrong code and an expired one the same error.
  @Test func aRefusedCodeIsAWrongCode() async {
    let client = client(
      answering: .response(
        status: 403,
        json: #"{"code": "otp_expired", "message": "Token has expired or is invalid"}"#))
    await #expect(throws: SessionError.wrongCode) {
      try await client.verify(email: "ana@example.com", code: "000000")
    }
  }

  @Test func anyOtherRefusalFails() async {
    let client = client(
      answering: .response(
        status: 429, json: #"{"code": "over_email_send_rate_limit", "message": "Too many"}"#))
    await #expect(throws: SessionError.request(.failed)) {
      try await client.sendCode(to: "ana@example.com")
    }
  }

  @Test(arguments: [
    (StubProtocol.Answer.failure(.notConnectedToInternet), SessionError.request(.offline)),
    (.failure(.cannotConnectToHost), .request(.serverUnreachable)),
    (
      .response(status: 503, json: #"{"message": "name resolution failed"}"#),
      .request(.serverUnreachable)
    ),
  ])
  func tellsWhyNoAnswerCame(answer: StubProtocol.Answer, expected: SessionError) async {
    let client = client(answering: answer)
    await #expect(throws: expected) { try await client.sendCode(to: "ana@example.com") }
  }
}
