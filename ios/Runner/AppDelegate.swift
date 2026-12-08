import AVFoundation
import Flutter
import Speech
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var packageInfoChannel: FlutterMethodChannel?
  private var focusBlockerChannel: FlutterMethodChannel?
  private var voiceInputChannel: FlutterMethodChannel?
  private var voiceEventChannel: FlutterEventChannel?
  private var voiceInputHandler: HumintVoiceInputHandler?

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

    if let voiceRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "HumintVoiceInput") {
      let handler = HumintVoiceInputHandler()
      let methodChannel = FlutterMethodChannel(
        name: "com.humint.app/voice_input",
        binaryMessenger: voiceRegistrar.messenger()
      )
      methodChannel.setMethodCallHandler { [weak handler] call, result in
        handler?.handle(call, result: result)
      }
      let eventChannel = FlutterEventChannel(
        name: "com.humint.app/voice_input_events",
        binaryMessenger: voiceRegistrar.messenger()
      )
      eventChannel.setStreamHandler(handler)
      voiceInputHandler = handler
      voiceInputChannel = methodChannel
      voiceEventChannel = eventChannel
    }
  }
}

private final class HumintVoiceInputHandler: NSObject, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var audioEngine = AVAudioEngine()
  private var speechRecognizer: SFSpeechRecognizer?
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var isStoppingOrCancelling = false
  private var lastPartialText = ""
  private var isUsingOnDevice = false

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      let idAvailable = SFSpeechRecognizer(locale: Locale(identifier: "id-ID"))?.isAvailable ?? false
      let enAvailable = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))?.isAvailable ?? false
      let defaultAvailable = SFSpeechRecognizer()?.isAvailable ?? false
      result(idAvailable || enAvailable || defaultAvailable)

    case "hasPermission":
      let speechOk = SFSpeechRecognizer.authorizationStatus() == .authorized
      let micOk = AVAudioSession.sharedInstance().recordPermission == .granted
      result(speechOk && micOk)

    case "requestPermission":
      SFSpeechRecognizer.requestAuthorization { speechStatus in
        guard speechStatus == .authorized else {
          DispatchQueue.main.async { result(false) }
          return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { micGranted in
          DispatchQueue.main.async { result(micGranted) }
        }
      }

    case "startListening":
      let args = call.arguments as? [String: Any]
      let localeId = (args?["localeId"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "id-ID"
      let preferOffline = (args?["preferOffline"] as? Bool) ?? true
      startListening(localeId: localeId, preferOffline: preferOffline, result: result)

    case "stopListening":
      isStoppingOrCancelling = true
      stopAudioPipeline(cancelTask: false)
      recognitionTask?.finish()
      emit(["type": "status", "status": "processing", "isOnDevice": isUsingOnDevice])
      result(nil)

    case "cancelListening":
      isStoppingOrCancelling = true
      lastPartialText = ""
      stopAudioPipeline(cancelTask: true)
      result(nil)

    case "openAppSettings":
      DispatchQueue.main.async {
        if let url = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(url) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
      }
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func startListening(localeId: String, preferOffline: Bool, result: @escaping FlutterResult) {
    let speechOk = SFSpeechRecognizer.authorizationStatus() == .authorized
    let micOk = AVAudioSession.sharedInstance().recordPermission == .granted
    guard speechOk && micOk else {
      emit([
        "type": "error",
        "code": "permission_denied",
        "message": "Microphone and speech recognition permissions are required.",
      ])
      result(false)
      return
    }

    stopAudioPipeline(cancelTask: true)
    isStoppingOrCancelling = false
    lastPartialText = ""

    let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)) ?? SFSpeechRecognizer()
    guard let recognizer = recognizer, recognizer.isAvailable else {
      emit([
        "type": "error",
        "code": "unavailable",
        "message": "Speech recognition is not available on this device.",
      ])
      result(false)
      return
    }
    speechRecognizer = recognizer

    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
      try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

      let request = SFSpeechAudioBufferRecognitionRequest()
      request.shouldReportPartialResults = true
      if #available(iOS 13.0, *), preferOffline, recognizer.supportsOnDeviceRecognition {
        request.requiresOnDeviceRecognition = true
        isUsingOnDevice = true
      } else {
        isUsingOnDevice = false
      }
      recognitionRequest = request

      let inputNode = audioEngine.inputNode
      let recordingFormat = inputNode.outputFormat(forBus: 0)
      inputNode.removeTap(onBus: 0)
      inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
        self?.recognitionRequest?.append(buffer)
        guard let self = self, let channelData = buffer.floatChannelData?[0] else { return }
        let frameCount = Int(buffer.frameLength)
        if frameCount > 0 {
          var sumSquares: Float = 0
          for idx in 0..<frameCount {
            let sample = channelData[idx]
            sumSquares += sample * sample
          }
          let rms = sqrt(sumSquares / Float(frameCount))
          let db = 20.0 * log10(max(rms, 1e-6))
          let normalized = Double(max(0.0, min(1.0, (db + 50.0) / 45.0)))
          self.emit([
            "type": "soundLevel",
            "soundLevel": normalized,
            "isOnDevice": self.isUsingOnDevice,
          ])
        }
      }

      audioEngine.prepare()
      try audioEngine.start()

      emit(["type": "status", "status": "listening", "isOnDevice": isUsingOnDevice])

      recognitionTask = recognizer.recognitionTask(with: request) { [weak self] taskResult, error in
        guard let self = self else { return }
        if let taskResult = taskResult {
          let text = taskResult.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
          if taskResult.isFinal {
            let finalText = text.isEmpty ? self.lastPartialText : text
            self.stopAudioPipeline(cancelTask: false)
            self.emit([
              "type": "final",
              "text": finalText,
              "isOnDevice": self.isUsingOnDevice,
            ])
            return
          } else if !text.isEmpty {
            self.lastPartialText = text
            self.emit([
              "type": "partial",
              "text": text,
              "isOnDevice": self.isUsingOnDevice,
            ])
          }
        }

        if let error = error {
          if self.isStoppingOrCancelling {
            self.isStoppingOrCancelling = false
            return
          }
          self.stopAudioPipeline(cancelTask: true)
          if !self.lastPartialText.isEmpty {
            self.emit([
              "type": "final",
              "text": self.lastPartialText,
              "isOnDevice": self.isUsingOnDevice,
            ])
          } else {
            self.emit([
              "type": "error",
              "code": "error",
              "message": error.localizedDescription,
            ])
          }
        }
      }

      result(true)
    } catch {
      stopAudioPipeline(cancelTask: true)
      emit([
        "type": "error",
        "code": "error",
        "message": error.localizedDescription,
      ])
      result(false)
    }
  }

  private func stopAudioPipeline(cancelTask: Bool) {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    audioEngine.inputNode.removeTap(onBus: 0)
    recognitionRequest?.endAudio()
    recognitionRequest = nil
    if cancelTask {
      recognitionTask?.cancel()
    }
    recognitionTask = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  private func emit(_ payload: [String: Any]) {
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(payload)
    }
  }
}
