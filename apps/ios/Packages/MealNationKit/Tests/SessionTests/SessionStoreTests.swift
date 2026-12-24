import Foundation
import Session
import Testing

@MainActor @Suite struct SessionStoreTests {
  /// A store that follows `client`, once it has reached `state`.
  private func session(
    following client: FakeSessionClient, reaching state: SessionStore.State
  ) async -> SessionStore {
    let session = SessionStore(client: client)
    Task { await session.follow() }
    await session.wait(for: state)
    #expect(session.state == state)
    return session
  }

  @Test func startsRestoring() {
    let session = SessionStore(client: FakeSessionClient())
    #expect(session.state == .restoring)
  }

  @Test func aStoredSessionSignsInOnLaunch() async {
    let userID = UUID()
    _ = await session(
      following: FakeSessionClient(storedUserID: userID), reaching: .signedIn(userID: userID))
  }

  @Test func noStoredSessionShowsSignIn() async {
    _ = await session(following: FakeSessionClient(), reaching: .signedOut(sessionEnded: false))
  }

  @Test func aSessionTheServerEndsShowsSignInAndSaysSo() async {
    let userID = UUID()
    let client = FakeSessionClient(storedUserID: userID)
    let session = await session(following: client, reaching: .signedIn(userID: userID))
    await client.endSession()
    await session.wait(for: .signedOut(sessionEnded: true))
    #expect(session.state == .signedOut(sessionEnded: true))
  }

  @Test(arguments: [nil, SessionError.request(.offline)])
  func signingOutForgetsTheSessionEvenOffline(failure: SessionError?) async {
    let userID = UUID()
    let client = FakeSessionClient(storedUserID: userID)
    if let failure { await client.fail(with: failure) }
    let session = await session(following: client, reaching: .signedIn(userID: userID))
    await session.signOut()
    await session.wait(for: .signedOut(sessionEnded: false))
    #expect(session.state == .signedOut(sessionEnded: false))
    #expect(await client.signOutCount == 1)

    _ = await self.session(following: client, reaching: .signedOut(sessionEnded: false))
  }
}
