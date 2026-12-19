import Foundation
import UIKit
import XCTest

public extension XCTestCase {
    /// A small PNG on disk, for code that reads image files such as notification attachments.
    func pngImageFile(size: CGSize = CGSize(width: 2, height: 1), color: UIColor = .clear) throws -> URL {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
        try XCTUnwrap(pngImage(size: size, color: color)).write(to: file)
        return file
    }

    func pngImage(size: CGSize, color: UIColor) -> Data? {
        UIGraphicsImageRenderer(size: size).image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }.pngData()
    }

    func waitForExpectations(_ timeout: Double, file _: StaticString = #file, line _: UInt = #line) {
        waitForExpectations(timeout: timeout, handler: nil)
    }

    func getEnvironmentVariable(_ key: String) -> String? {
        ProcessInfo.processInfo.environment[key]
    }

    func XCTAssertMatches(
        _ actual: String?,
        regex: String,
        file: StaticString = #file,
        line: UInt = #line
    ) {
        XCTAssertNotNil(actual, file: file, line: line)

        let matches = actual!.matches(regex: regex)

        if !matches {
            XCTFail("\(actual) does not match pattern: \(regex)", file: file, line: line)
        }
    }

    // A convenient function to fail a test function, if an object is nil.
    // Using this function is a good alternative to using force_cast because
    // failing the test function will not exit the test suite early. We let all the tests
    // in the test suite run.
    func notNilOrFail<T>(_ object: T?, file: StaticString = #file, line: UInt = #line) -> T? {
        if object == nil {
            XCTFail("expected \(String(describing: object)) to not be nil, but it is.", file: file, line: line)
        }

        return object
    }

    func skipRunningTest(
        file: StaticString = #file,
        line: UInt = #line
    ) throws {
        try XCTSkipIf(true, nil, file: file, line: line)
    }
}
