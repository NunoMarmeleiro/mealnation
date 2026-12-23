import Foundation
import Session
import Supabase
import SupabaseBackend
import Testing

/// The real sign-in against local Supabase, with the code read from Mailpit. Needs `supabase start`;
/// run with `SUPABASE_INTEGRATION=1 swift test --filter SupabaseBackendTests`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SUPABASE_INTEGRATION"] == "1"))
struct SignInFlowTests {
  static let config = SupabaseConfig(
    url: URL(string: "http://127.0.0.1:54321")!,
    // The fixed publishable key of every local Supabase stack.
    publishableKey: "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH")
  static let mailpit = URL(string: "http://127.0.0.1:54324")!

  struct MemberRow: Decodable {
    let role: String
    let joinedAt: Date?
    enum CodingKeys: String, CodingKey {
      case role
      case joinedAt = "joined_at"
    }
  }

  @Test func aNewEmailSignsInWithTheMailedCodeAndGetsAHouseholdOfOne() async throws {
    let storage = InMemoryAuthStorage()
    let connection = SupabaseConnection(config: Self.config, storage: storage)
    let auth = SupabaseSessionClient(connection: connection)
    let email = "sign-in-\(UUID().uuidString.prefix(8).lowercased())@example.com"

    try await auth.sendCode(to: email)
    let code = try await Self.latestCode(sentTo: email)
    try await auth.verify(email: email, code: code)
    let userID = try #require(await auth.currentUserID())

    let members: [MemberRow] = try await connection.client.from("household_members")
      .select("role, joined_at").execute().value
    #expect(members.map(\.role) == ["owner"])

    // The next launch finds the stored session.
    let relaunched = SupabaseSessionClient(
      connection: SupabaseConnection(config: Self.config, storage: storage))
    #expect(await relaunched.currentUserID() == userID)

    try await relaunched.signOut()
    let afterSignOut = SupabaseSessionClient(
      connection: SupabaseConnection(config: Self.config, storage: storage))
    #expect(await afterSignOut.currentUserID() == nil)
  }

  @Test func aWrongCodeDoesNotSignIn() async throws {
    let auth = SupabaseSessionClient(
      connection: SupabaseConnection(config: Self.config, storage: InMemoryAuthStorage()))
    let email = "wrong-code-\(UUID().uuidString.prefix(8).lowercased())@example.com"
    try await auth.sendCode(to: email)
    let code = try await Self.latestCode(sentTo: email)
    let wrong = code == "000000" ? "111111" : "000000"
    await #expect(throws: SessionError.wrongCode) {
      try await auth.verify(email: email, code: wrong)
    }
    #expect(await auth.currentUserID() == nil)
  }

  /// The server really ends the session: another device signs the user out everywhere.
  @MainActor @Test func aSessionRevokedOnAnotherDeviceShowsSignIn() async throws {
    let storage = InMemoryAuthStorage()
    let connection = SupabaseConnection(config: Self.config, storage: storage)
    let auth = SupabaseSessionClient(connection: connection)
    let email = "revoked-\(UUID().uuidString.prefix(8).lowercased())@example.com"
    try await auth.sendCode(to: email)
    try await auth.verify(email: email, code: try await Self.latestCode(sentTo: email))
    let userID = try #require(await auth.currentUserID())

    let otherStorage = InMemoryAuthStorage()
    let key = "sb-127-auth-token"
    try otherStorage.store(key: key, value: try #require(try storage.retrieve(key: key)))
    let other = SupabaseConnection(config: Self.config, storage: otherStorage)

    let session = SessionStore(client: auth)
    let following = Task { await session.follow() }
    defer { following.cancel() }
    #expect(await eventually { session.state == .signedIn(userID: userID) })
    try await other.client.auth.signOut(scope: .global)
    _ = try? await connection.client.auth.refreshSession()
    #expect(await eventually { session.state == .signedOut(sessionEnded: true) })
  }

  /// Polls Mailpit for the newest message to `email` and returns the 6-digit code in it.
  static func latestCode(sentTo email: String) async throws -> String {
    struct Search: Decodable {
      struct Message: Decodable {
        let id: String
        enum CodingKeys: String, CodingKey { case id = "ID" }
      }
      let messages: [Message]
    }
    struct Message: Decodable {
      let text: String
      enum CodingKeys: String, CodingKey { case text = "Text" }
    }

    var search = URLComponents(
      url: mailpit.appending(path: "api/v1/search"), resolvingAgainstBaseURL: false)!
    search.queryItems = [URLQueryItem(name: "query", value: "to:\(email)")]
    for _ in 0..<20 {
      let (data, _) = try await URLSession.shared.data(from: search.url!)
      if let id = try JSONDecoder().decode(Search.self, from: data).messages.first?.id {
        let (body, _) = try await URLSession.shared.data(
          from: mailpit.appending(path: "api/v1/message/\(id)"))
        let text = try JSONDecoder().decode(Message.self, from: body).text
        if let match = text.firstMatch(of: /\b[0-9]{6}\b/) { return String(match.output) }
      }
      try await Task.sleep(for: .milliseconds(250))
    }
    throw CancellationError()
  }
}

/// Keeps the session in memory, standing in for the Keychain between "launches".
final class InMemoryAuthStorage: AuthLocalStorage, @unchecked Sendable {
  private let lock = NSLock()
  private var values: [String: Data] = [:]

  func store(key: String, value: Data) throws { lock.withLock { values[key] = value } }
  func retrieve(key: String) throws -> Data? { lock.withLock { values[key] } }
  func remove(key: String) throws { _ = lock.withLock { values.removeValue(forKey: key) } }
}
