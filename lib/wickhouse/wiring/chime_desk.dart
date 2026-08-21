import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import 'glass_cabinet.dart';
import 'hush_log.dart';

@pragma('vm:entry-point')
Future<void> lanternBackgroundMessage(RemoteMessage _) async {}

/// Notification plumbing: registration, token, and the address a tap carries.
class ChimeDesk {
  ChimeDesk(this._cabinet, {required this.armed});

  static const int _registerPolls = 8;
  static const int _registerPollsAfterConsent = 13;
  static const Duration _registerStep = Duration(milliseconds: 470);

  final GlassCabinet _cabinet;
  final bool armed;

  FirebaseMessaging? _messaging;
  Future<void>? _warmFuture;
  Future<bool>? _consentFuture;
  String? _token;

  /// Set by the conductor when it has already consumed the launching tap via
  /// the native scene handoff. Firebase's own `getInitialMessage` would then
  /// re-park the very URL that just opened the view, so a *later* clean launch
  /// would replay it — the exact "stuck on the push screen" regression.
  bool _skipInitialMessage = false;

  void suppressInitialMessage() {
    _skipInitialMessage = true;
  }

  /// Called when a tap arrives while the app is already running.
  void Function(String address)? onAddress;

  /// Called when a token appears after the first request already went out.
  void Function(String token)? onToken;

  String? get token => _token;

  Future<void> warm() => _warmFuture ??= _warm();

  Future<void> _warm() async {
    if (!armed) return;
    final messaging = FirebaseMessaging.instance;
    _messaging = messaging;

    // When the launcher tap was already consumed via the scene handoff we
    // must not re-read it from Firebase — the URL would then be stashed as a
    // "waiting" one and replayed on the next clean start.
    if (!_skipInitialMessage) {
      final opening = await messaging.getInitialMessage().timeout(
        const Duration(milliseconds: 3600),
        onTimeout: () => null,
      );
      final opened = opening == null ? null : _addressIn(opening.data);
      if (opened != null) await _cabinet.parkWaiting(opened);
    }

    FirebaseMessaging.onBackgroundMessage(lanternBackgroundMessage);
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    messaging.onTokenRefresh.listen((value) {
      _token = value;
      onToken?.call(value);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final address = _addressIn(message.data);
      if (address == null) return;
      final handler = onAddress;
      if (handler == null) {
        _cabinet.parkWaiting(address);
      } else {
        handler(address);
      }
    });

    await _awaitRegistration();
    _token = await messaging.getToken();
  }

  String? _addressIn(Map<String, dynamic> payload) {
    for (final key in const <String>[
      'url',
      'link',
      'target',
      'deeplink',
      'deep_link',
    ]) {
      final value = payload[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    for (final nest in const <String>['data', 'payload']) {
      final nested = payload[nest];
      if (nested is Map) {
        final found = _addressIn(Map<String, dynamic>.from(nested));
        if (found != null) return found;
      }
    }
    return null;
  }

  /// The messaging token stays null until the OS has registered the app, so the
  /// registration token is polled for first.
  Future<void> _awaitRegistration({int polls = _registerPolls}) async {
    final messaging = _messaging;
    if (messaging == null) return;
    for (var attempt = 0; attempt < polls; attempt++) {
      try {
        if ((await messaging.getAPNSToken())?.isNotEmpty ?? false) return;
      } catch (_) {}
      await Future<void>.delayed(_registerStep);
    }
  }

  Future<bool> canInvite() async {
    if (!armed || _cabinet.chimeRefusedBySystem) return false;
    final messaging = _messaging;
    if (messaging == null) return false;
    final status =
        (await messaging.getNotificationSettings()).authorizationStatus;
    if (status == AuthorizationStatus.denied) {
      await _cabinet.markChimeRefusedBySystem();
      return false;
    }
    return status == AuthorizationStatus.notDetermined ||
        status == AuthorizationStatus.provisional;
  }

  Future<bool> invite() => _consentFuture ??= _invite().whenComplete(
    () => _consentFuture = null,
  );

  Future<bool> _invite() async {
    final messaging = _messaging;
    if (!armed || messaging == null) return false;

    final outcome = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final granted =
        outcome.authorizationStatus == AuthorizationStatus.authorized ||
        outcome.authorizationStatus == AuthorizationStatus.provisional;

    await _cabinet.setChimeAllowed(granted);
    if (!granted &&
        outcome.authorizationStatus == AuthorizationStatus.denied) {
      await _cabinet.markChimeRefusedBySystem();
    }
    if (granted) {
      // Registration takes noticeably longer right after consent is given.
      await _awaitRegistration(polls: _registerPollsAfterConsent);
      _token = await messaging.getToken();
      final fresh = _token;
      if (fresh != null && fresh.isNotEmpty) onToken?.call(fresh);
    }
    hush(() => '[JL.CHIME] consent granted=$granted');
    return granted;
  }
}
