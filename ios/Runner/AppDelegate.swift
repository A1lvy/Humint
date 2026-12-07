import Flutter
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var packageInfoChannel: FlutterMethodChannel?
  private var focusBlockerChannel: FlutterMethodChannel?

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

    if let focusRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "HumintFocusBlocker") {
      let focusChannel = FlutterMethodChannel(
        name: "com.humint.app/focus_blocker",
        binaryMessenger: focusRegistrar.messenger()
      )
      focusChannel.setMethodCallHandler { call, result in
        let defaults = UserDefaults.standard
        switch call.method {
        case "getCapabilities":
          result([
            "supportsSystemAppBlocking": false,
            "supportsInstalledAppsQuery": false,
            "hasUsageAccessPermission": false,
            "hasOverlayPermission": false,
            "hasExactAlarmPermission": true,
            "hasNotificationPermission": true,
            "isIgnoringBatteryOptimizations": true,
            "isXiaomiHyperOs": false,
            "deviceManufacturer": "Apple",
            "platformMode": "ios_guided",
          ])
        case "getInstalledApps":
          result([])
        case "requestUsageAccessPermission",
             "requestOverlayPermission",
             "requestExactAlarmPermission",
             "requestIgnoreBatteryOptimizations",
             "openOemAutostartSettings",
             "openOemBackgroundSettings":
          result(nil)
        case "openAppNotificationSettings":
          DispatchQueue.main.async {
            let targetUrlString: String
            if #available(iOS 16.0, *) {
              targetUrlString = UIApplication.openNotificationSettingsURLString
            } else {
              targetUrlString = UIApplication.openSettingsURLString
            }
            if let url = URL(string: targetUrlString), UIApplication.shared.canOpenURL(url) {
              UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
          }
          result(nil)
        case "syncFocusConfig":
          if let args = call.arguments as? [String: Any] {
            if let blocked = args["blockedPackages"] as? [String] {
              defaults.set(blocked, forKey: "humint_focus_blocked_packages")
            }
            if let allowed = args["allowedPackages"] as? [String] {
              defaults.set(allowed, forKey: "humint_focus_allowed_packages")
            }
          }
          result(nil)
        case "startNativeBlockingSession":
          if let args = call.arguments as? [String: Any] {
            defaults.set(true, forKey: "humint_focus_is_active")
            defaults.set(args["sessionId"] as? String ?? "", forKey: "humint_focus_session_id")
            if let scheduleId = args["scheduleId"] as? String, !scheduleId.isEmpty {
              defaults.set(scheduleId, forKey: "humint_focus_schedule_id")
            } else {
              defaults.removeObject(forKey: "humint_focus_schedule_id")
            }
            defaults.set(args["label"] as? String ?? "Mode Fokus", forKey: "humint_focus_label")
            if let endEpochMs = (args["endEpochMs"] as? NSNumber)?.int64Value {
              defaults.set(endEpochMs, forKey: "humint_focus_end_epoch_ms")
            }
            if let blocked = args["blockedPackages"] as? [String] {
              defaults.set(blocked, forKey: "humint_focus_blocked_packages")
            }
            if let allowed = args["allowedPackages"] as? [String] {
              defaults.set(allowed, forKey: "humint_focus_allowed_packages")
            }
            defaults.set(args["wasAutomatic"] as? Bool ?? false, forKey: "humint_focus_was_automatic")
            defaults.set(0, forKey: "humint_focus_blocked_attempts")
          }
          result(nil)
        case "stopNativeBlockingSession":
          defaults.set(false, forKey: "humint_focus_is_active")
          defaults.removeObject(forKey: "humint_focus_session_id")
          defaults.removeObject(forKey: "humint_focus_schedule_id")
          defaults.removeObject(forKey: "humint_focus_label")
          defaults.set(0, forKey: "humint_focus_end_epoch_ms")
          defaults.set(false, forKey: "humint_focus_was_automatic")
          result(nil)
        case "ensureNativeEnforcement":
          result(false)
        case "updateActiveSession":
          if let args = call.arguments as? [String: Any] {
            if let label = args["label"] as? String {
              defaults.set(label, forKey: "humint_focus_label")
            }
            if let endEpochMs = (args["endEpochMs"] as? NSNumber)?.int64Value {
              defaults.set(endEpochMs, forKey: "humint_focus_end_epoch_ms")
            }
            if let blocked = args["blockedPackages"] as? [String] {
              defaults.set(blocked, forKey: "humint_focus_blocked_packages")
            }
            if let allowed = args["allowedPackages"] as? [String] {
              defaults.set(allowed, forKey: "humint_focus_allowed_packages")
            }
          }
          result(nil)
        case "getNativeFocusState":
          var isActive = defaults.bool(forKey: "humint_focus_is_active")
          let endEpochMs = (defaults.object(forKey: "humint_focus_end_epoch_ms") as? NSNumber)?.int64Value ?? 0
          let nowEpochMs = Int64(Date().timeIntervalSince1970 * 1000)
          if isActive && endEpochMs > 0 && nowEpochMs >= endEpochMs {
            isActive = false
            defaults.set(false, forKey: "humint_focus_is_active")
          }
          var state: [String: Any] = [
            "isActive": isActive,
            "endEpochMs": endEpochMs,
            "blockedAttemptsCount": defaults.integer(forKey: "humint_focus_blocked_attempts"),
            "wasAutomatic": defaults.bool(forKey: "humint_focus_was_automatic"),
            "isEnforcementActive": false,
            "endedByAlarm": false,
          ]
          if let sessionId = defaults.string(forKey: "humint_focus_session_id"), !sessionId.isEmpty {
            state["sessionId"] = sessionId
          }
          if let scheduleId = defaults.string(forKey: "humint_focus_schedule_id"), !scheduleId.isEmpty {
            state["scheduleId"] = scheduleId
          }
          if let label = defaults.string(forKey: "humint_focus_label"), !label.isEmpty {
            state["label"] = label
          }
          result(state)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      focusBlockerChannel = focusChannel
    }
  }
}
