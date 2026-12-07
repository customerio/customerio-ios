@_spi(Internal) import CioInternalCommon
import Foundation

/// The client that sends background push receipts (`BackgroundDeliveryHttpClient`, overridden in the
/// graph). The real one has a URL session of its own, which would send to the unreachable host and
/// fail; this one builds the same `/track` body and sends it through the replay network, so the
/// receipt is an output, `http.post`, answered when time passes like every other request.
final class ReplayBackgroundDeliveryClient: BackgroundDeliveryHttpClient, @unchecked Sendable {
    private let network: HttpClient
    /// A reachable-looking host: what an output's `path` and `host` read from, never contacted
    private let trackURL = URL(string: "https://cdp.customer.io/v1/track")!

    init(network: HttpClient) {
        self.network = network
    }

    func sendTrackEvent(
        _ request: BackgroundTrackRequest,
        completion: @escaping (Result<Void, BackgroundDeliveryHttpError>) -> Void
    ) {
        var body: [String: Any] = ["event": request.eventName, "properties": request.properties]
        if let anonymousId = request.anonymousId {
            body["anonymousId"] = anonymousId
        } else {
            body["userId"] = request.userId
        }
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            return completion(.failure(.invalidRequest))
        }
        network.request(HttpRequestParams(method: "POST", url: trackURL, headers: nil, body: data)) { result in
            switch result {
            case .success: completion(.success(()))
            case .failure: completion(.failure(.transport))
            }
        }
    }
}
