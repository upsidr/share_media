import Flutter
import UIKit
#if SWIFT_PACKAGE
import share_media_extension
#endif

class ShareMediaApiImpl: OnMediaReceivedStreamHandler, ShareMediaHostApi {
    private var eventSink: PigeonEventSink<SharedMedia>?
    private var pendingURL: URL?
    private var maxBytes: Int64?

    func setMaxBytes(maxBytes: Int64?) throws {
        self.maxBytes = maxBytes
    }

    override func onListen(withArguments arguments: Any?, sink: PigeonEventSink<SharedMedia>) {
        eventSink = sink
        // Process pending URL if exists
        if let url = pendingURL {
            forward(url: url)
            pendingURL = nil
        }
    }

    override func onCancel(withArguments arguments: Any?) {
        eventSink = nil
        pendingURL = nil
    }

    public func forward(url: URL) {
        // If eventSink is not set yet, save the URL for later processing
        guard let sink = eventSink else {
            pendingURL = url
            return
        }

        let components = URLComponents(string: url.absoluteString)
        guard let queryItems = components?.queryItems else {
            sink.error(code: "invalidUrl", message: "Query items is nil", details: nil)
            return
        }
        guard let typeString = queryItems.first(where: { $0.name == "type" })?.value,
              let typeInt = Int(typeString),
              let mediaType = SharedMediaType(rawValue: typeInt) else {
            sink.error(code: "invalidUrl", message: "Type is missing or invalid", details: nil)
            return
        }
        guard let token = queryItems.first(where: { $0.name == "token" })?.value, !token.isEmpty else {
            sink.error(code: "invalidUrl", message: "Token is missing", details: nil)
            return
        }
        guard UUID(uuidString: token) != nil else {
            sink.error(code: "invalidUrl", message: "Token format is invalid", details: nil)
            return
        }
        guard let appGroupId = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String,
              let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId)
        else {
            sink.error(code: "invalidConfig", message: "AppGroupId not configured", details: nil)
            return
        }
        let fileName = cacheFileName(for: token)
        let fileURL = appGroupURL.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            sink.error(code: "invalidToken", message: "No file found for token", details: nil)
            return
        }
        if let maxBytes,
           let size = (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.size] as? NSNumber,
           size.int64Value > maxBytes {
            try? FileManager.default.removeItem(at: fileURL)
            sink.error(code: "fileTooLarge", message: "Shared media exceeds the size limit.", details: nil)
            return
        }

        // Move file from App Group to host tmp/ for automatic OS cleanup
        let tmpURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(fileName)
        do {
            try FileManager.default.moveItem(at: fileURL, to: tmpURL)
        } catch {
            sink.error(code: "fileError", message: "Failed to move file to tmp: \(error.localizedDescription)", details: nil)
            return
        }

        sink.success(SharedMedia(path: tmpURL.path, type: mediaType))
    }
}
