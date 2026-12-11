@_spi(Internal) import CioInternalCommon
import Foundation

/// The runner beneath the SDK's own direct requests (`HttpRequestRunner`, overridden in the graph),
/// such as the background push receipt. The SDK's client still checks its API host and key and builds
/// the `/track` request, headers and timestamp included; the live runner would send it through a URL
/// session to the unreachable host and fail. This one hands it to the replay network instead, so the
/// receipt is an output, `http.post`, answered when time passes like every other request.
final class ReplayHttpRequestRunner: HttpRequestRunner {
    private let network: HttpClient

    init(network: HttpClient) {
        self.network = network
    }

    func request(params: HttpRequestParams, session: URLSession, onComplete: @escaping (Data?, HTTPURLResponse?, Error?) -> Void) {
        network.request(params) { result in
            switch result {
            case .success(let data):
                onComplete(data, HTTPURLResponse(url: params.url, statusCode: 200, httpVersion: nil, headerFields: nil), nil)
            case .failure(let error):
                onComplete(nil, nil, error)
            }
        }
    }

    func downloadFile(url: URL, fileType: DownloadFileType, session: URLSession, onComplete: @escaping (URL?) -> Void) {
        network.downloadFile(url: url, fileType: fileType, onComplete: onComplete)
    }
}
