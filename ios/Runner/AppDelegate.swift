import Flutter
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var packageInfoChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }

    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HumintPackageInfo") {
      let channel = FlutterMethodChannel(
        name: "com.humint.app/package_info",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        if call.method == "getPackageInfo" {
          let info = Bundle.main.infoDictionary
          let version = (info?["CFBundleShortVersionString"] as? String) ?? ""
          let buildNumber = (info?["CFBundleVersion"] as? String) ?? ""
          result([
            "version": version,
            "buildNumber": buildNumber,
          ])
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      packageInfoChannel = channel
    }
  }
}
