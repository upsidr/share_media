import Flutter
import UIKit

private var kURLScheme: String {
    guard let bundleId = Bundle.main.bundleIdentifier else {
        assertionFailure("[share_media] Bundle.main.bundleIdentifier is nil.")
        return ""
    }
    return "ShareMedia-\(bundleId)"
}

public class ShareMediaPlugin: NSObject, FlutterPlugin {
    private static let instance = ShareMediaPlugin()

    public static func register(with registrar: FlutterPluginRegistrar) {
        OnMediaReceivedStreamHandler.register(with: registrar.messenger(), streamHandler: instance.apiHandler)
        ShareMediaHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance.apiHandler)
        registrar.addApplicationDelegate(instance)
    }

    private let apiHandler = ShareMediaApiImpl()

    public func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [AnyHashable : Any] = [:]) -> Bool {
        if let url = launchOptions[UIApplication.LaunchOptionsKey.url] as? URL {
            if url.scheme == kURLScheme {
                apiHandler.forward(url: url)
            }
        }
        return true
    }

    public func application(_ application: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        if url.scheme != kURLScheme {
            return false
        }
        apiHandler.forward(url: url)
        return true
    }

    public func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([Any]) -> Void) -> Bool {
        if let url = userActivity.webpageURL {
            if url.scheme == kURLScheme {
                apiHandler.forward(url: url)
                return true
            }
        }
        return false
    }
}
