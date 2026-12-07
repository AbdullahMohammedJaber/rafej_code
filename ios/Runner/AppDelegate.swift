import Flutter
import GoogleMaps
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Google Maps (branch location picker, driver map): the key is
    // `MAPS_API_KEY` in .env, compiled into Dart (--dart-define-from-file)
    // and handed over here through `rafeg/maps` → `provideKey` before the
    // first map. A map created without a key crashes the app on iOS, so Dart
    // shows a notice instead when this returns false.
    var mapsReady = false
    if let registrar = self.registrar(forPlugin: "RafegMaps") {
      FlutterMethodChannel(name: "rafeg/maps", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in
          if call.method == "provideKey" {
            if !mapsReady, let key = call.arguments as? String, !key.isEmpty {
              mapsReady = GMSServices.provideAPIKey(key)
            }
            result(mapsReady)
          } else {
            result(FlutterMethodNotImplemented)
          }
        }
    }
    // Notifications shown while the app is open (flutter_local_notifications)
    // and their taps come through this delegate.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
