import Foundation
import Session
import Testing

@MainActor @Suite struct SessionStoreTests {
  @Test func startsRestoring() {
    let session = SessionStore(client: FakeSessionClient())
    #expect(session.state == .restoring)
  }

  @Test func aStoredSessionSignsInOnLaunch() async {
    let userID = UUID()
    let session = SessionStore(client: FakeSessionClient(storedUserID: userID))
    await session.restore()
    #expect(session.state == .signedIn(userID: userID))
  }

  @Test func noStoredSessionShowsSignIn() async {
    let session = SessionStore(client: FakeSessionClient())
    await session.restore()
    #expect(session.state == .signedOut)
  }

  @Test func signingOutForgetsTheSession() async {
    let client = FakeSessionClient(storedUserID: UUID())
    let session = SessionStore(client: client)
    await session.restore()
    await session.signOut()
    #expect(session.state == .signedOut)
    #expect(await client.signOutCount == 1)

    let nextLaunch = SessionStore(client: client)
    await nextLaunch.restore()
    #expect(nextLaunch.state == .signedOut)
  }
}
