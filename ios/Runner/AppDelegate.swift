import Flutter
import GoogleMaps
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets local notifications show while the app is in the foreground.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // Without a key the app never creates a map view (that would crash).
    if let key = Self.googleMapsApiKey() {
      GMSServices.provideAPIKey(key)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// The optional `GOOGLE_MAPS_API_KEY_IOS` of the bundled env file (each
  /// flavor bundles only its own).
  private static func googleMapsApiKey() -> String? {
    for flavor in ["dev", "prod"] {
      let asset = FlutterDartProject.lookupKey(forAsset: ".env.\(flavor)")
      guard let path = Bundle.main.path(forResource: asset, ofType: nil),
        let contents = try? String(contentsOfFile: path, encoding: .utf8)
      else { continue }
      for line in contents.components(separatedBy: .newlines) {
        let parts = line.split(separator: "=", maxSplits: 1)
        guard parts.count == 2,
          parts[0].trimmingCharacters(in: .whitespaces) == "GOOGLE_MAPS_API_KEY_IOS"
        else { continue }
        let key = parts[1].trimmingCharacters(
          in: CharacterSet(charactersIn: " \"'"))
        return key.isEmpty ? nil : key
      }
    }
    return nil
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Google's SDK ends the app when its URL scheme is missing, so Dart asks
    // which schemes are registered before starting Google sign-in.
    FlutterMethodChannel(
      name: "com.wheelwise.app/url_schemes",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "registered" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]]
      result((types ?? []).flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] })
    }
  }
}
