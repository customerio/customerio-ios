import CioInternalCommon
import Foundation
import XCTest

// Class that interacts with static files stored in SampleDataFiles resources directory.
//
// Instead of storing long Swift Strings full of data, we store static files in a directory in the Tests/ directory.
// Then, we can read in those files as Strings and use them in test functions.
//
// In order to obtain sample files:
// 1. Plug iPhone into your Computer.
// 2. Run a sample iPhone app to make it save files that you care about into the app's file storage.
// 3. Open Xcode > Window > Devices and Simulators > Select your iPhone that's plugged in > Select app in Installed App
// section > Select "..." icon > Download container.
// 4. You can now browse the files saved to the app. Copy and paste files from there that you care about.
public class SampleDataFilesUtil {
    public init() {}

    private let sampleDataFilesRootDirectoryName = "SampleDataFiles"
}

extension SampleDataFilesUtil {
    // Read file contents from a static file stored in the Tests/ source code.
    // Thanks, https://useyourloaf.com/blog/add-resources-to-swift-packages/
    func readFileContents(fileName: String, subdirectory: String?) -> String {
        let filenameWithoutExtension = String(fileName.split(separator: ".")[0])
        let filenameExtension = String(fileName.split(separator: ".").last!)
        var directoryToSaveFiles = sampleDataFilesRootDirectoryName
        if let subdirectory = subdirectory {
            directoryToSaveFiles += "/\(subdirectory)"
        }

        guard let pathString = Bundle.module.url(
            forResource: filenameWithoutExtension,
            withExtension: filenameExtension,
            subdirectory: directoryToSaveFiles
        ) else {
            fatalError(
                "\(directoryToSaveFiles)/\(filenameWithoutExtension).\(filenameExtension) not found in Tests/\(directoryToSaveFiles)"
            )
        }

        guard let fileContentsString = try? String(contentsOf: pathString, encoding: .utf8) else {
            fatalError("File \(pathString.absoluteString) not able to read it as a String")
        }

        return fileContentsString
    }
}
