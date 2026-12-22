@testable import CioInternalCommon
import Foundation
import SharedTests
import XCTest

class DownloadFileTests: XCTestCase {
    private let session = URLSession(configuration: StubURLProtocol.configuration)
    private let image = URL(string: "https://cdn.example.com/card.png")!

    func test_downloadFile_givenCarouselCard_expectFile() {
        StubURLProtocol.respond = { _ in (200, Data("image".utf8)) }

        XCTAssertNotNil(download(as: .pushCarouselCard))
    }

    func test_downloadFile_givenCarouselCardAnsweredWithAnError_expectNoFile() {
        StubURLProtocol.respond = { _ in (404, Data("placeholder image".utf8)) }

        XCTAssertNil(download(as: .pushCarouselCard))
    }

    func test_downloadFile_givenCarouselCardOver5MB_expectNoFile() {
        StubURLProtocol.respond = { _ in (200, Data(count: 5 * 1024 * 1024 + 1)) }

        XCTAssertNil(download(as: .pushCarouselCard))
    }

    func test_downloadFile_givenCarouselCardWhoseLengthIsOver5MB_expectStoppedAtItsFirstBytes() {
        LargeImageProtocol.serve(bytes: 6 * 1024 * 1024, sayingLength: true)

        XCTAssertNil(download(as: .pushCarouselCard, session: LargeImageProtocol.session))
        // URLSession gives the length with the first bytes, so the download stops after a piece or two of 1 MB.
        XCTAssertLessThanOrEqual(LargeImageProtocol.bytesSent, 2 * 1024 * 1024)
    }

    func test_downloadFile_givenCarouselCardOver5MBWithoutALength_expectStoppedSoonAfter5MB() {
        LargeImageProtocol.serve(bytes: 20 * 1024 * 1024, sayingLength: false)

        XCTAssertNil(download(as: .pushCarouselCard, session: LargeImageProtocol.session))
        XCTAssertLessThan(LargeImageProtocol.bytesSent, 8 * 1024 * 1024)
    }

    func test_downloadFile_givenRichPushImageOver5MB_expectFileAsBefore() {
        LargeImageProtocol.serve(bytes: 6 * 1024 * 1024, sayingLength: true)

        XCTAssertNotNil(download(as: .richPushImage, session: LargeImageProtocol.session))
    }

    func test_downloadFile_givenCarouselCardFromALinkThatIsNotHttp_expectFile() {
        let dataLink = URL(string: "data:image/png;base64,\(Data("image".utf8).base64EncodedString())")!

        XCTAssertNotNil(download(dataLink, as: .pushCarouselCard, session: URLSession(configuration: .ephemeral)))
    }

    func test_downloadFile_givenRichPushImageAnsweredWithAnError_expectFileAsBefore() {
        StubURLProtocol.respond = { _ in (404, Data("placeholder image".utf8)) }

        XCTAssertNotNil(download(as: .richPushImage))
    }

    private func download(_ url: URL? = nil, as fileType: DownloadFileType, session: URLSession? = nil) -> URL? {
        var file: URL?
        let downloaded = expectation(description: "download finished")
        UrlRequestHttpRequestRunner().downloadFile(url: url ?? image, fileType: fileType, session: session ?? self.session) {
            file = $0
            downloaded.fulfill()
        }
        wait(for: [downloaded], timeout: 5)
        return file
    }
}

/// Serves an image in 1 MB pieces a few milliseconds apart, like a slow network, and counts what it sent before the
/// download stopped it.
private final class LargeImageProtocol: URLProtocol {
    static let session = URLSession(configuration: {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [LargeImageProtocol.self]
        return configuration
    }())

    private static let counter = DispatchQueue(label: "LargeImageProtocol")
    private static var bytes = 0
    private static var sayingLength = false
    private static var sent = 0
    static var bytesSent: Int { counter.sync { sent } }

    static func serve(bytes: Int, sayingLength: Bool) {
        counter.sync {
            self.bytes = bytes
            self.sayingLength = sayingLength
            sent = 0
        }
    }

    private var clientThread: Thread?
    private var modes: [String] = []
    private var stopped = false

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        // URLProtocol answers on the thread that started it.
        clientThread = Thread.current
        modes = [RunLoop.current.currentMode ?? .default].map(\.rawValue)
        let length = Self.counter.sync { Self.sayingLength ? Self.bytes : nil }
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: length.map { ["Content-Length": String($0)] })
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        sendNextPieceSoon()
    }

    override func stopLoading() {
        stopped = true
    }

    private func sendNextPieceSoon() {
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.005) { [self] in
            guard let clientThread else { return }
            perform(#selector(sendNextPiece), on: clientThread, with: nil, waitUntilDone: false, modes: modes)
        }
    }

    @objc private func sendNextPiece() {
        guard !stopped else { return }
        let piece = Self.counter.sync { () -> Int in
            let piece = min(1024 * 1024, Self.bytes - Self.sent)
            Self.sent += piece
            return piece
        }
        guard piece > 0 else { return client?.urlProtocolDidFinishLoading(self) ?? () }
        client?.urlProtocol(self, didLoad: Data(count: piece))
        sendNextPieceSoon()
    }
}
