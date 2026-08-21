import Flutter
import UIKit
import UserNotifications

/// Captures the notification address that launched a terminated app.
///
/// Firebase's swizzled path returns nil from `getInitialMessage()` for a
/// killed-app tap — the OS delivers the response through the scene callback
/// only. Writing it to user defaults under the same key the preferences
/// plugin uses (its `flutter.` prefix is what bridges the two sides) means
/// the Dart side can read it as an ordinary preference and clear it.
class SceneDelegate: FlutterSceneDelegate {
  static let firstTapKey = "flutter.jl_first_tap"

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    guard
      let response = connectionOptions.notificationResponse,
      let address = Self.address(
        inside: response.notification.request.content.userInfo
      )
    else { return }

    let defaults = UserDefaults.standard
    defaults.set(address, forKey: Self.firstTapKey)
    defaults.synchronize()

    #if DEBUG
    NSLog("[JL.TAP] captured address from cold-tap payload")
    #endif
  }

  private static func address(
    inside payload: [AnyHashable: Any]
  ) -> String? {
    // Ordering matches the Dart side of the extractor — the first candidate
    // that carries a non-empty string wins.
    let candidates = ["url", "link", "target", "deeplink", "deep_link"]

    func firstValue(in dictionary: [AnyHashable: Any]) -> String? {
      for candidate in candidates {
        guard let value = dictionary[candidate] as? String else { continue }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
      }
      return nil
    }

    if let direct = firstValue(in: payload) { return direct }

    for container in ["data", "payload"] {
      if let nested = payload[container] as? [AnyHashable: Any],
         let value = firstValue(in: nested) {
        return value
      }
    }
    return nil
  }
}
