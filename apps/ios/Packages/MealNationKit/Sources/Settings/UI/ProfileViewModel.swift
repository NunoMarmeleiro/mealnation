import Foundation
import Observation

/// The signed-in user's profile and households, reloaded each time the Settings tab appears.
@MainActor @Observable
public final class ProfileViewModel {
  /// The last user loaded; a failed reload keeps it, since slightly old data beats a blank screen.
  public private(set) var user: SignedInUser?
  public private(set) var errorMessage: String?
  private let repository: any ProfileRepository

  public init(repository: any ProfileRepository) {
    self.repository = repository
  }

  public var displayName: String {
    let name = user?.profile.name?.trimmingCharacters(in: .whitespaces) ?? ""
    return name.isEmpty ? "No name yet" : name
  }

  public func load() async {
    do throws(ProfileError) {
      user = try await repository.signedInUser()
      errorMessage = nil
    } catch {
      switch error {
      case .request(let failure):
        errorMessage = failure.message(couldNot: "load your profile")
      }
    }
  }
}
