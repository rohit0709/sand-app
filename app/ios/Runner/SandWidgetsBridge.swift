import Flutter
import UIKit
import WidgetKit

/// The app side of the widgets (ios/SandWidgets): `publish` stores today's
/// snapshot in the shared App Group and asks WidgetKit to redraw; links from a
/// widget (sand://today, sand://sleep, sand://start/<id>) are handed to Dart,
/// or kept until Dart asks with `takeLink` when the tap launched SAND.
final class SandWidgetsBridge: NSObject, FlutterSceneLifeCycleDelegate {
  private var channel: FlutterMethodChannel?
  private var pending: String?

  func register(_ registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "sand/widgets", binaryMessenger: registrar.messenger())
    self.channel = channel
    registrar.addSceneDelegate(self)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "publish":
        guard let json = call.arguments as? String else {
          return result(FlutterError(code: "args", message: "snapshot JSON", details: nil))
        }
        UserDefaults(suiteName: "group.dev.trainingos.trainingOs")?.set(Data(json.utf8), forKey: "snapshot")
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      case "takeLink":
        result(self?.pending)
        self?.pending = nil
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func handle(_ url: URL?) -> Bool {
    guard let url = url, url.scheme == "sand" else { return false }
    pending = url.absoluteString
    channel?.invokeMethod("open", arguments: url.absoluteString)
    return true
  }

  func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
             options connectionOptions: UIScene.ConnectionOptions?) -> Bool {
    handle(connectionOptions?.urlContexts.first?.url)
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    handle(URLContexts.first?.url)
  }
}
