import Foundation

/// Why a request got no answer, for each repository to turn into its feature's error.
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
}
