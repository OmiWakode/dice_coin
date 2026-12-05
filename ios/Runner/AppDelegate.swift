import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var hapticsChannel: FlutterMethodChannel?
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
