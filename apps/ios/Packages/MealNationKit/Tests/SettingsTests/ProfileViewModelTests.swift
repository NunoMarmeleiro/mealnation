import Domain
import Foundation
import Settings
import Testing

@MainActor @Suite struct ProfileViewModelTests {
  let ada = SignedInUser(
    profile: Profile(id: UUID(), name: "Ada"),
    households: [Member(householdID: UUID(), role: .owner)])

  @Test func showsTheSignedInUserOnceLoaded() async {
    let viewModel = ProfileViewModel(repository: FakeProfileRepository(user: ada))
    await viewModel.load()
    #expect(viewModel.user == ada)
    #expect(viewModel.errorMessage == nil)
  }

  @Test func explainsAFailedLoad() async {
    let viewModel = ProfileViewModel(repository: FakeProfileRepository(user: nil))
    await viewModel.load()
    #expect(viewModel.user == nil)
    #expect(viewModel.errorMessage != nil)
  }

  @Test func explainsASignedOutLoadDifferentlyFromAFailure() async {
    let signedOut = ProfileViewModel(
      repository: FakeProfileRepository(user: nil, failure: .signedOut))
    let failed = ProfileViewModel(repository: FakeProfileRepository(user: nil, failure: .failed))
    await signedOut.load()
    await failed.load()
    #expect(signedOut.errorMessage != nil)
    #expect(failed.errorMessage != nil)
    #expect(signedOut.errorMessage != failed.errorMessage)
  }

  @Test(arguments: [
    (
      ProfileError.offline,
      "Couldn't load your profile. Check your connection, then try again."
    ),
    (.serverUnreachable, "Couldn't reach the server. Try again in a few minutes."),
    (.failed, "Couldn't load your profile. Try again in a few minutes."),
  ])
  func blamesTheConnectionOnlyWhenOffline(failure: ProfileError, message: String) async {
    let viewModel = ProfileViewModel(
      repository: FakeProfileRepository(user: nil, failure: failure))
    await viewModel.load()
    #expect(viewModel.errorMessage == message)
  }

  @Test func forgetsTheLastUserOnceSignedOut() async {
    let repository = FakeProfileRepository(user: ada)
    let viewModel = ProfileViewModel(repository: repository)
    await viewModel.load()
    await repository.setUser(nil, failure: .signedOut)
    await viewModel.load()
    #expect(viewModel.user == nil)
  }

  @Test func keepsTheLastUserWhenAReloadFails() async {
    let repository = FakeProfileRepository(user: ada)
    let viewModel = ProfileViewModel(repository: repository)
    await viewModel.load()
    await repository.setUser(nil)
    await viewModel.load()
    #expect(viewModel.user == ada)
    #expect(viewModel.errorMessage != nil)
  }

  @Test func clearsTheErrorWhenAReloadWorks() async {
    let repository = FakeProfileRepository(user: nil)
    let viewModel = ProfileViewModel(repository: repository)
    await viewModel.load()
    await repository.setUser(ada)
    await viewModel.load()
    #expect(viewModel.user == ada)
    #expect(viewModel.errorMessage == nil)
  }

  @Test(arguments: [nil, "", "  "])
  func namesAnUnnamedProfile(name: String?) async {
    let user = SignedInUser(profile: Profile(id: UUID(), name: name), households: [])
    let viewModel = ProfileViewModel(repository: FakeProfileRepository(user: user))
    await viewModel.load()
    #expect(viewModel.displayName == "No name yet")
  }

  @Test func namesANamedProfile() async {
    let viewModel = ProfileViewModel(repository: FakeProfileRepository(user: ada))
    await viewModel.load()
    #expect(viewModel.displayName == "Ada")
  }
}
