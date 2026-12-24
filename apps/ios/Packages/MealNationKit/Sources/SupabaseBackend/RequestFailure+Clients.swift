import Common
import Foundation
import OpenAPIRuntime
import Supabase

extension RequestFailure {
  /// Reads what any of our clients throws: supabase-swift's auth and PostgREST, and the generated
  /// `api` client. A repository first catches the refusals its feature names.
  package init(_ error: any Error) {
    switch error {
    case let error as ClientError:
      self.init(error.underlyingError)
    case AuthError.api(_, _, _, let response):
      self.init(statusCode: response.statusCode)
    case let error as HTTPError:
      self.init(statusCode: error.response.statusCode)
    case let error as PostgrestError:
      self = error.isServerUnreachable ? .serverUnreachable : .failed
    case let error as URLError:
      self.init(error.code)
    default:
      self = .failed
    }
  }

  /// The gateway itself answers 503 or 504 when the service behind it is down or silent.
  init(statusCode: Int) {
    self = [503, 504].contains(statusCode) ? .serverUnreachable : .failed
  }

  private init(_ code: URLError.Code) {
    switch code {
    case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff:
      self = .offline
    case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .timedOut,
      .networkConnectionLost:
      self = .serverUnreachable
    default:
      self = .failed
    }
  }
}

extension PostgrestError {
  /// supabase-swift drops the HTTP status, so this goes by the codes PostgREST documents as 503 or
  /// 504. Without a code, the gateway answered instead of PostgREST.
  fileprivate var isServerUnreachable: Bool {
    guard let code else { return true }
    return ["PGRST000", "PGRST001", "PGRST002", "PGRST003"].contains(code)
      || code.hasPrefix("08") || (code.hasPrefix("53") && code != "53400")
  }
}
