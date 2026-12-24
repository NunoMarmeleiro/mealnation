import Foundation
import Session
import Supabase
import SupabaseBackend
import Testing

/// What the app shows when an expired access token is refreshed. Runs without Supabase: a stub
/// answers the refresh.
@MainActor @Suite struct SessionEndTests {
  let userID = UUID()

  @Test func aRefusedRefreshShowsSignInAndSaysSo() async throws {
    let app = try launch(
      answering: .response(
        status: 400,
        json: #"{"code": "refresh_token_not_found", "message": "Invalid Refresh Token"}"#))
    defer { app.following.cancel() }
    #expect(await eventually { app.session.state == .signedOut(sessionEnded: true) })
  }

  @Test(arguments: [
    StubProtocol.Answer.failure(.notConnectedToInternet),
    .response(status: 500, json: #"{"code": "unexpected_failure", "message": "Failed"}"#),
  ])
  func aRefreshThatOnlyFailsKeepsTheUserSignedIn(answer: StubProtocol.Answer) async throws {
    let app = try launch(answering: answer)
    defer { app.following.cancel() }
    #expect(await eventually { app.session.state == .signedIn(userID: userID) })
    await #expect(throws: (any Error).self) { try await app.connection.accessToken() }
    #expect(app.session.state == .signedIn(userID: userID))
    // What a relaunch would find: the stored session is still there.
    #expect(await SupabaseSessionClient(connection: app.connection).currentUserID() == userID)
  }

  @Test func signingOutOfflineShowsSignInWithoutTheMessage() async throws {
    let app = try launch(answering: .failure(.notConnectedToInternet))
    defer { app.following.cancel() }
    #expect(await eventually { app.session.state == .signedIn(userID: userID) })
    await app.session.signOut()
    #expect(await eventually { app.session.state == .signedOut(sessionEnded: false) })
  }

  private struct App {
    let session: SessionStore
    let connection: SupabaseConnection
    let following: Task<Void, Never>
  }

  /// The app as launched with a stored session whose access token has expired.
  private func launch(answering answer: StubProtocol.Answer) throws -> App {
    let url = StubProtocol.url(answering: answer)
    let connection = SupabaseConnection(
      config: SupabaseConfig(url: url, publishableKey: "sb_publishable_stub"),
      storage: try expiredSession(of: userID, at: url), session: StubProtocol.session)
    let session = SessionStore(client: SupabaseSessionClient(connection: connection))
    return App(
      session: session, connection: connection, following: Task { await session.follow() })
  }
}

/// What a device stores for a user of the Supabase at `url` whose access token has expired.
func expiredSession(of userID: UUID, at url: URL) throws -> InMemoryAuthStorage {
  let expired = Supabase.Session(
    accessToken: "expired-access-token", tokenType: "bearer", expiresIn: 3600,
    expiresAt: Date.now.addingTimeInterval(-3600).timeIntervalSince1970,
    refreshToken: "refresh-token",
    user: User(
      id: userID, appMetadata: [:], userMetadata: [:], aud: "authenticated",
      createdAt: .now, updatedAt: .now))
  let storage = InMemoryAuthStorage()
  // supabase-swift names the key after the host's first label.
  let project = try #require(url.host()?.split(separator: ".").first)
  try storage.store(key: "sb-\(project)-auth-token", value: JSONEncoder().encode(expired))
  return storage
}

extension SessionClient {
  /// The user a launch would start with.
  func currentUserID() async -> UUID? {
    for await userID in signedInUserIDs() { return userID }
    return nil
  }
}

/// Whether `condition` becomes true within 10 seconds.
@MainActor func eventually(_ condition: () -> Bool) async -> Bool {
  let deadline = ContinuousClock.now + .seconds(10)
  while !condition(), ContinuousClock.now < deadline {
    try? await Task.sleep(for: .milliseconds(5))
  }
  return condition()
}
