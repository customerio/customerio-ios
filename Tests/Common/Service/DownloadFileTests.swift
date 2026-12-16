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
