import Foundation

/// One user's personal settings. The name may be empty until the user sets it.
public struct Profile: Equatable, Sendable {
  public let id: UUID
  public let name: String?

  public init(id: UUID, name: String?) {
    self.id = id
    self.name = name
  }
}
