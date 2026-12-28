import Foundation

/// Answers each request with what was registered for its host, so tests can run in parallel.
final class StubProtocol: URLProtocol {
  enum Answer: Sendable {
    case response(status: Int, json: String)
    case failure(URLError.Code)
  }

  struct Sent: Sendable {
    let url: URL
    let body: Data
  }

  private static let lock = NSLock()
  nonisolated(unsafe) private static var answers: [String: Answer] = [:]
  nonisolated(unsafe) private static var sent: [String: [Sent]] = [:]

  static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubProtocol.self]
    return URLSession(configuration: configuration)
  }()

  /// `auth` answers the requests to Supabase Auth, when they need another answer.
  static func url(answering answer: Answer, auth: Answer? = nil) -> URL {
    let host = "\(UUID().uuidString.lowercased()).test"
    lock.withLock {
      answers[host] = answer
      answers["\(host)/auth"] = auth
    }
    return URL(string: "http://\(host)")!
  }

  /// What was sent to the Supabase at `url`, oldest first.
  static func requests(to url: URL) -> [Sent] {
    lock.withLock { sent[url.host() ?? ""] ?? [] }
  }

  private static func record(_ request: URLRequest, to url: URL) {
    var body = request.httpBody ?? Data()
    // URLSession hands a body to a URLProtocol as a stream.
    if let stream = request.httpBodyStream {
      stream.open()
      defer { stream.close() }
      var buffer = [UInt8](repeating: 0, count: 4096)
      while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
        body.append(contentsOf: buffer[..<count])
      }
    }
    lock.withLock { sent[url.host() ?? "", default: []].append(Sent(url: url, body: body)) }
  }

  private static func answer(to url: URL) -> Answer? {
    guard let host = url.host() else { return nil }
    return lock.withLock {
      (url.path().hasPrefix("/auth/") ? answers["\(host)/auth"] : nil) ?? answers[host]
    }
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func stopLoading() {}

  override func startLoading() {
    guard let url = request.url, let answer = Self.answer(to: url) else {
      client?.urlProtocol(self, didFailWithError: URLError(.badURL))
      return
    }
    Self.record(request, to: url)
    switch answer {
    case .failure(let code):
      client?.urlProtocol(self, didFailWithError: URLError(code))
    case .response(let status, let json):
      let response = HTTPURLResponse(
        url: url, statusCode: status, httpVersion: nil,
        headerFields: [
          "Content-Type": "application/json", "X-Supabase-Api-Version": "2024-01-01",
        ])!
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: Data(json.utf8))
      client?.urlProtocolDidFinishLoading(self)
    }
  }
}
