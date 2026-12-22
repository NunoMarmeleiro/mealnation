import Foundation

/// Why the service gave no answer, for each repository to turn into its feature's error.
enum RequestFailure {
  case offline
  case serverUnreachable
  case other

  init(_ error: any Error) {
    switch (error as? URLError)?.code {
    case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff:
      self = .offline
    case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .timedOut,
      .networkConnectionLost:
      self = .serverUnreachable
    default:
      self = .other
    }
  }

  /// The gateway itself answers 503 or 504 when the service behind it is down or silent.
  init(statusCode: Int) {
    self = [503, 504].contains(statusCode) ? .serverUnreachable : .other
  }
}
