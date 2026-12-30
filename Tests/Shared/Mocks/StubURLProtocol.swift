import Foundation

/// Answers a test's URL requests instead of the network. `respond` gives the status and body for a request, or `nil`
/// for a request that never gets an answer.
public final class StubURLProtocol: URLProtocol {
    public static var respond: (URLRequest) -> (status: Int, body: Data)? = { _ in nil }

    /// A configuration whose sessions send every request here.
    public static var configuration: URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return configuration
    }

    override public class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override public class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override public func startLoading() {
        guard let url = request.url, let answer = Self.respond(request),
              let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: nil)
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: answer.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override public func stopLoading() {}
}
