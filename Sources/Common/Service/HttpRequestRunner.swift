import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/**
 Exists to be able to mock http requests so we can test our HttpClient's response handling logic.
 */
public protocol HttpRequestRunner: AutoMockable {
    func request(
        params: HttpRequestParams,
        session: URLSession,
        onComplete: @escaping (Data?, HTTPURLResponse?, Error?) -> Void
    )
    func downloadFile(url: URL, fileType: DownloadFileType, session: URLSession, onComplete: @escaping (URL?) -> Void)
}

// sourcery: InjectRegisterShared = "HttpRequestRunner"
public class UrlRequestHttpRequestRunner: HttpRequestRunner {
    /**
     Note: When mocking request, open JSON file, convert to `Data`.
     */
    public func request(
        params: HttpRequestParams,
        session: URLSession,
        onComplete: @escaping (Data?, HTTPURLResponse?, Error?) -> Void
    ) {
        var request = URLRequest(url: params.url)
        request.httpMethod = params.method
        request.httpBody = params.body
        params.headers?.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }

        session.dataTask(with: request) { data, response, error in
            /*
             /// uncomment when running HTTP tests on local machine for debugging
             print("----------------- HTTP logs start -----------------")
             print("\(request.httpMethod) - \(request.url?.absoluteString)")
             print("Request body: \(request.httpBody?.string)")
             print(data?.string)
             print(error?.localizedDescription)
             print("----------------- HTTP logs end   -----------------")
             */
            onComplete(data, response as? HTTPURLResponse, error)
        }.resume()
    }

    public func downloadFile(
        url: URL,
        fileType: DownloadFileType,
        session: URLSession,
        onComplete: @escaping (URL?) -> Void
    ) {
        let directoryURL = fileType.directoryToSaveFiles(fileManager: FileManager.default)
        var sizeWatches: [NSKeyValueObservation] = []

        let task = session.downloadTask(with: url) { tempLocation, response, _ in
            sizeWatches.forEach { $0.invalidate() }
            guard let tempLocation = tempLocation, let response, let suggestedFileName = response.suggestedFilename,
                  fileType.accepts(response, file: tempLocation)
            else {
                return onComplete(nil)
            }

            // create a unique file name so when trying to move temp file to destination it doesn't give an exception
            let uniqueFileName = UUID().uuidString + "_" + suggestedFileName
            let destinationURL = directoryURL
                .appendingPathComponent(uniqueFileName)

            do {
                // confirm that directories all created because we may have created a new sub-directory
                try FileManager.default.createDirectory(
                    at: directoryURL,
                    withIntermediateDirectories: true,
                    attributes: nil
                )

                // Now attempt the move
                try FileManager.default.moveItem(at: tempLocation, to: destinationURL)
            } catch {
                // XXX: log error when error handling for the customer enabled

                return onComplete(nil)
            }

            onComplete(destinationURL)
        }
        if let maxBytes = fileType.maxBytes {
            // Stops once the length the server gives or the bytes so far pass the limit, as Android does, so an
            // oversized file doesn't use the user's data or the time the extension has. URLSession reports the length
            // with the first bytes of the body rather than with the headers, so that's when an oversized file stops.
            let stopWhenTooLarge = { (task: URLSessionDownloadTask, _: NSKeyValueObservedChange<Int64>) in
                if task.countOfBytesExpectedToReceive > maxBytes || task.countOfBytesReceived > maxBytes {
                    task.cancel()
                }
            }
            sizeWatches = [
                task.observe(\.countOfBytesExpectedToReceive, changeHandler: stopWhenTooLarge),
                task.observe(\.countOfBytesReceived, changeHandler: stopWhenTooLarge)
            ]
        }
        task.resume()
    }
}
