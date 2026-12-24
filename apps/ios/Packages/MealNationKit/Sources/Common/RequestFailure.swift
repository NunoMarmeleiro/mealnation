/// Why a request to the server failed, whatever the feature. A feature's error wraps it in one case
/// and adds only its own refusals (ADR-0020).
public enum RequestFailure: Equatable, Sendable {
  /// The device has no network at all.
  case offline
  /// The server gave no answer: it is down, or nothing listens at its address.
  case serverUnreachable
  /// Anything else, such as an error the server reports.
  case failed

  /// What to tell the user. `action` completes "Couldn't …", such as "load your profile".
  public func message(couldNot action: String) -> String {
    switch self {
    case .offline: "Couldn't \(action). Check your connection, then try again."
    case .serverUnreachable: "Couldn't reach the server. Try again in a few minutes."
    case .failed: "Couldn't \(action). Try again in a few minutes."
    }
  }
}
