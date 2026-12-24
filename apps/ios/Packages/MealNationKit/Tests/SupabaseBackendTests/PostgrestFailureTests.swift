import Common
import Foundation
import Supabase
import SupabaseBackend
import Testing

/// How the errors of a direct read and of a Postgres function become a `RequestFailure`. Runs
/// without Supabase: a stub answers.
@Suite struct PostgrestFailureTests {
  enum Call: CaseIterable { case read, function }

  /// What supabase-swift throws for a call that gets this answer.
  private func error(of call: Call, answering answer: StubProtocol.Answer) async throws -> any Error
  {
    let client = SupabaseConnection(
      config: SupabaseConfig(
        url: StubProtocol.url(answering: answer), publishableKey: "sb_publishable_stub"),
      storage: InMemoryAuthStorage(), session: StubProtocol.session
    ).client
    return try #require(
      await #expect(throws: (any Error).self) {
        switch call {
        case .read: try await client.from("foods").select().retry(enabled: false).execute()
        case .function: try await client.rpc("copy_week").execute()
        }
      })
  }

  /// supabase-swift drops the status of an error with a JSON message, so the code has to tell.
  @Test(
    arguments: Call.allCases,
    [
      #"{"message": "name resolution failed"}"#,
      "<html>service unavailable</html>",
      #"{"code": "PGRST000", "message": "no connection"}"#,
      #"{"code": "PGRST002", "message": "no schema cache"}"#,
      #"{"code": "08006", "message": "connection failure"}"#,
      #"{"code": "53300", "message": "too many connections"}"#,
    ])
  func a503IsServerUnreachable(call: Call, body: String) async throws {
    let error = try await error(of: call, answering: .response(status: 503, json: body))
    #expect(RequestFailure(error) == .serverUnreachable)
  }

  @Test(arguments: Call.allCases)
  func aTimeoutWaitingForPostgresIsServerUnreachable(call: Call) async throws {
    let error = try await error(
      of: call,
      answering: .response(status: 504, json: #"{"code": "PGRST003", "message": "timed out"}"#))
    #expect(RequestFailure(error) == .serverUnreachable)
  }

  @Test(arguments: Call.allCases)
  func noNetworkIsOffline(call: Call) async throws {
    let error = try await error(of: call, answering: .failure(.notConnectedToInternet))
    #expect(RequestFailure(error) == .offline)
  }

  @Test(
    arguments: Call.allCases,
    [
      (401, #"{"code": "42501", "message": "permission denied for table foods"}"#),
      (500, #"{"code": "53400", "message": "configuration limit exceeded"}"#),
      (404, #"{"code": "PGRST205", "message": "no such table"}"#),
      (500, "<html>error</html>"),
    ])
  func anyOtherRefusalFails(call: Call, answer: (status: Int, body: String)) async throws {
    let error = try await error(
      of: call, answering: .response(status: answer.status, json: answer.body))
    #expect(RequestFailure(error) == .failed)
  }

  /// A repository reads a business rule's code before it asks for a `RequestFailure` (ADR-0017).
  @Test func aBusinessRefusalKeepsItsCode() async throws {
    let error = try await error(
      of: .function,
      answering: .response(status: 400, json: #"{"code": "P0001", "message": "week_not_empty"}"#))
    #expect((error as? PostgrestError)?.message == "week_not_empty")
    #expect(RequestFailure(error) == .failed)
  }
}
