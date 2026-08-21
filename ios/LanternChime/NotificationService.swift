import UserNotifications

#if canImport(FirebaseMessaging)
import FirebaseMessaging
#endif

/// Enriches an incoming notification with its rich-media payload before it is
/// shown. Firebase downloads the referenced media; the fallback path presents
/// the notification unchanged.
final class NotificationService: UNNotificationServiceExtension {
  private var deliver: ((UNNotificationContent) -> Void)?
  private var editable: UNMutableNotificationContent?

  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    deliver = contentHandler
    editable = request.content.mutableCopy() as? UNMutableNotificationContent

    guard let editable else {
      contentHandler(request.content)
      return
    }

    #if canImport(FirebaseMessaging)
    Messaging.serviceExtension().populateNotificationContent(
      editable,
      withContentHandler: contentHandler
    )
    #else
    contentHandler(editable)
    #endif
  }

  /// Called if the extension is about to be terminated; deliver whatever we
  /// have rather than lose the notification.
  override func serviceExtensionTimeWillExpire() {
    guard let deliver, let editable else { return }
    deliver(editable)
  }
}
