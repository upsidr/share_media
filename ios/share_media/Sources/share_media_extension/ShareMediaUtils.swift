import Foundation

let kCacheFilePrefix = "com.upsider.share_media."
let kCacheFileSuffix = ".cache"

public func cacheFileName(for token: String) -> String {
    "\(kCacheFilePrefix)\(token)\(kCacheFileSuffix)"
}

/// Get the URL scheme
///
/// This method should be called from the share extension.
func getURLScheme() -> String {
    // On the share extension, the bundle identifier is like "com.upsider.shareMediaExample.Share".
    guard let bundleId = Bundle.main.bundleIdentifier else {
        assertionFailure("[share_media] Bundle.main.bundleIdentifier is nil in share extension.")
        return ""
    }
    let appID = bundleId.components(separatedBy: ".").dropLast().joined(separator: ".")
    return "ShareMedia-\(appID)"
}
