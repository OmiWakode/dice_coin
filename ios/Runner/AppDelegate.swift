import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var hapticsChannel: FlutterMethodChannel?
  private var preferencesChannel: FlutterMethodChannel?
  private lazy var mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
  private lazy var rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
  private lazy var heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "cheeseball.dice_coin/haptics",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      let args = call.arguments as? [String: Any]
      let kind = (args?["kind"] as? String) ?? "dice"

      switch call.method {
      case "prepare":
        DispatchQueue.main.async {
          self.prepareGenerators(for: kind)
        }
        result(true)

      case "impact":
        let rawIntensity = (args?["intensity"] as? NSNumber)?.doubleValue ?? 0.5
        let clamped = max(0.05, min(1.0, rawIntensity))
        let scaledIntensity = max(0.62, min(1.0, 0.62 + clamped * 0.38))

        DispatchQueue.main.async {
          let generator = self.generator(for: kind, intensity: clamped)
          generator.impactOccurred(intensity: CGFloat(scaledIntensity))
          generator.prepare()
        }
        result(true)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.hapticsChannel = channel

    let prefsChannel = FlutterMethodChannel(
      name: "cheeseball.dice_coin/preferences",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    prefsChannel.setMethodCallHandler { call, result in
      let defaults = UserDefaults.standard
      switch call.method {
      case "load":
        let themeMode = defaults.string(forKey: "dice_coin.theme_mode") ?? "system"
        let hasHaptics = defaults.object(forKey: "dice_coin.haptics_enabled") != nil
        let hapticsEnabled = hasHaptics ? defaults.bool(forKey: "dice_coin.haptics_enabled") : true
        result([
          "themeMode": themeMode,
          "hapticsEnabled": hapticsEnabled,
        ])
      case "save":
        let args = call.arguments as? [String: Any]
        if let themeMode = args?["themeMode"] as? String {
          defaults.set(themeMode, forKey: "dice_coin.theme_mode")
        }
        if let hapticsEnabled = args?["hapticsEnabled"] as? Bool {
          defaults.set(hapticsEnabled, forKey: "dice_coin.haptics_enabled")
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.preferencesChannel = prefsChannel
  }

  private func prepareGenerators(for kind: String) {
    if kind != "coin" {
      mediumGenerator.prepare()
    }
    rigidGenerator.prepare()
    heavyGenerator.prepare()
  }

  private func generator(for kind: String, intensity: Double) -> UIImpactFeedbackGenerator {
    if kind == "coin" {
      return intensity >= 0.68 ? heavyGenerator : rigidGenerator
    }
    if intensity < 0.46 {
      return mediumGenerator
    }
    if intensity < 0.66 {
      return rigidGenerator
    }
    return heavyGenerator
  }
}
