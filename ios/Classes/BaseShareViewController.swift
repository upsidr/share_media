import UIKit
import Social

private func generateCacheToken() -> String {
    UUID().uuidString
}

open class BaseShareViewController: SLComposeServiceViewController {
    private var appGroupID: String? {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String else {
            debugPrint("[share_media] 'AppGroupId' key is missing from Info.plist. Add it to your Share Extension target.")
            return nil
        }
        return id
    }

    override public func isContentValid() -> Bool {
        return true
    }

    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard appGroupID != nil else {
            debugPrint("[share_media] Cannot process share: AppGroupId not configured")
            self.completeRequest()
            return
        }
        guard let item = self.extensionContext?.inputItems.first as? NSExtensionItem else {
            self.completeRequest()
            return
        }
        var found = false
        guard let attachments = item.attachments else {
            self.completeRequest()
            return
        }
        for item in attachments {
            if item.hasItemConformingToTypeIdentifier("public.image") {
                found = true
                item.loadItem(forTypeIdentifier: "public.image", options: nil) { [weak self] (data, error) in
                    guard let this = self, error == nil else { return }
                    if let url = data as? URL {
                        guard let token = this.copyFile(url: url) else {
                            this.completeRequest()
                            return
                        }
                        this.openApp(token: token, isPdf: false)
                        this.completeRequest()
                        return
                    }
                    if let data = data as? Data {
                        guard let image = UIImage(data: data), let token = this.writeImage(image) else {
                            this.completeRequest()
                            return
                        }
                        this.openApp(token: token, isPdf: false)
                        this.completeRequest()
                        return
                    }
                    this.completeRequest()
                }
                break
            }
            let pdfIdentifier: String? = if item.hasItemConformingToTypeIdentifier("public.pdf") {
                "public.pdf"
            } else if item.hasItemConformingToTypeIdentifier("com.adobe.pdf") {
                "com.adobe.pdf"
            } else {
                nil
            }
            if let pdfIdentifier = pdfIdentifier {
                found = true
                item.loadItem(forTypeIdentifier: pdfIdentifier, options: nil) { [weak self] (data, error) in
                    guard let this = self, error == nil else { return }
                    if let url = data as? URL {
                        guard let token = this.copyFile(url: url) else {
                            this.completeRequest()
                            return
                        }
                        this.openApp(token: token, isPdf: true)
                        this.completeRequest()
                        return
                    }
                    this.completeRequest()
                }
                break
            }
        }
        if !found {
            self.completeRequest()
        }
    }

    override public func configurationItems() -> [Any]! {
        return []
    }

    private func completeRequest() {
        self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }

    private func writeImage(_ image: UIImage) -> String? {
        let fileManager = FileManager.default
        guard let appGroupID = appGroupID,
              let containerURL = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return nil
        }
        let token = generateCacheToken()
        let destinationURL = containerURL.appendingPathComponent(cacheFileName(for: token))
        do {
            try image.pngData()?.write(to: destinationURL)
        } catch {
            return nil
        }
        return token
    }

    private func copyFile(url: URL) -> String? {
        let fileManager = FileManager.default
        guard let appGroupID = appGroupID,
              let containerURL = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return nil
        }
        let token = generateCacheToken()
        let destinationURL = containerURL.appendingPathComponent(cacheFileName(for: token))
        do {
            try fileManager.copyItem(at: url, to: destinationURL)
        } catch {
            return nil
        }
        return token
    }

    private func openApp(token: String, isPdf: Bool) {
        let launchURL = URL(string: "\(getURLScheme()):/share")!
        // type: 0 = image, 1 = pdf (matches SharedMediaType in EventChannelMethods.g.swift)
        let type = isPdf ? 1 : 0
        let url = launchURL.appending(queryItems: [
            URLQueryItem(name: "token", value: token),
            URLQueryItem(name: "type", value: String(type))
        ])
        openURL(url)
    }

    @objc private func openURL(_ url: URL) {
        var responder: UIResponder? = self
        while responder != nil {
            if let application = responder as? UIApplication {
                application.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = responder?.next
        }
    }
}
