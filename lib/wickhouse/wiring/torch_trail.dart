import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../settings/lamp_settings.dart';
import 'hush_log.dart';
import 'visitor_voice.dart';

/// Owns the attribution SDK and the tracking prompt.
///
/// The prompt has its own memoised future, deliberately separate from the SDK
/// start: a request made while the app is not frontmost returns the current
/// status without presenting anything, and folding it into the start future
/// would mean it is never attempted again in this process.
class TorchTrail {
  TorchTrail(this._voice);

  final VisitorVoice _voice;

  AppsflyerSdk? _sdk;
  Map<String, dynamic>? _install;
  Map<String, dynamic>? _reopen;
  Map<String, dynamic>? _deepLink;

  Future<void>? _openFuture;
  Future<void>? _consentFuture;

  final Completer<void> _installSettled = Completer<void>();
  final Completer<void> _deepLinkSettled = Completer<void>();

  /// Asks for tracking consent, at most once per process.
  Future<void> requestConsent() => _consentFuture ??= _requestConsent();

  Future<void> _requestConsent() async {
    if (!Platform.isIOS) return;
    try {
      var status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.notDetermined) return;

      await _waitUntilFrontmost();
      await Future<void>.delayed(
        const Duration(milliseconds: LampSettings.attPromptDelayMs),
      );
      status = await AppTrackingTransparency.requestTrackingAuthorization();

      // Still undecided means the prompt was never presented — the app was not
      // frontmost when it was asked for. Wait for the foreground and try once.
      if (status == TrackingStatus.notDetermined) {
        await _waitUntilFrontmost();
        status = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      hush(() => '[JL.TRAIL] consent status=$status');
    } catch (error) {
      hush(() => '[JL.TRAIL] consent failed: $error');
    }
  }

  /// A cold start reports the lifecycle late, so a null state is treated as
  /// frontmost rather than waited on forever.
  Future<void> _waitUntilFrontmost() async {
    final binding = WidgetsBinding.instance;
    await binding.endOfFrame;
    for (var attempt = 0; attempt < 12; attempt++) {
      final state = binding.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) return;
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
  }

  Future<void> open() => _openFuture ??= _open();

  Future<void> _open() async {
    if (!LampSettings.remotePathArmed) {
      _settleAll();
      return;
    }
    try {
      // Consent first: the SDK is told to wait for it, and awaiting the same
      // future here means nothing asks twice.
      await requestConsent();

      final sdk = AppsflyerSdk(
        AppsFlyerOptions(
          afDevKey: LampSettings.trailKey,
          appId: LampSettings.iosStoreId,
          showDebug: kDebugMode,
          timeToWaitForATTUserAuthorization: 5,
        ),
      );
      _sdk = sdk;
      sdk.onInstallConversionData(_takeInstall);
      sdk.onAppOpenAttribution((raw) => _reopen = _unwrap(raw));
      sdk.onDeepLinking((result) {
        final event = result.deepLink?.clickEvent;
        if (event != null) _deepLink = Map<String, dynamic>.from(event);
        if (!_deepLinkSettled.isCompleted) _deepLinkSettled.complete();
      });
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (error) {
      hush(() => '[JL.TRAIL] open failed: $error');
      _settleAll();
    }
  }

  Future<void> _takeInstall(dynamic raw) async {
    try {
      final received = _unwrap(raw);
      final status = received['status']?.toString().toLowerCase();

      // The SDK reports {status: failure, data: "Request failed"} when it
      // cannot reach its own servers. That map is an error, not attribution —
      // merging it would poison the body for the rest of the process.
      final broke =
          status == 'failure' ||
          (received['af_status'] == null && received.containsKey('status'));

      hush(
        () =>
            '[JL.TRAIL] install status=$status '
            'af_status=${received['af_status']} keys=${received.keys.toList()}',
      );

      if (broke) {
        _install = <String, dynamic>{};
      } else if (received['af_status'] == 'Organic') {
        // A paid install is sometimes reported organic on the first run; give
        // the servers a moment and ask again over the lookup API.
        await Future<void>.delayed(
          const Duration(seconds: LampSettings.organicRecheckSeconds),
        );
        _install = await _lookup() ?? received;
      } else {
        _install = received;
      }
    } catch (error) {
      hush(() => '[JL.TRAIL] install parse failed: $error');
      _install = <String, dynamic>{};
    } finally {
      if (!_installSettled.isCompleted) _installSettled.complete();
    }
  }

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is! Map) return <String, dynamic>{};
    final map = Map<String, dynamic>.from(raw);
    final nested = map['payload'];
    return nested is Map ? Map<String, dynamic>.from(nested) : map;
  }

  /// Re-reads attribution over the lookup API. On iOS this is keyed by the
  /// numeric store id — the bundle id returns empty data.
  Future<Map<String, dynamic>?> _lookup() async {
    final uid = await trailId();
    if (uid == null || uid.isEmpty) return null;
    try {
      final base = LampSettings.lookupBase;
      final joiner = base.contains('?') ? '&' : '?';
      final target = Uri.parse(
        '$base$joiner'
        'app_id=${LampSettings.iosStoreId}&device_id=$uid',
      );
      final response = await _voice
          .get(
            target,
            headers: <String, String>{
              'Authorization': 'Bearer ${LampSettings.trailKey}',
            },
          )
          .timeout(const Duration(seconds: LampSettings.lookupTimeoutSeconds));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> awaitSignals({
    Duration installCeiling = const Duration(
      seconds: LampSettings.signalWaitSeconds,
    ),
  }) async {
    await open();
    await Future.wait<void>(<Future<void>>[
      _installSettled.future.timeout(installCeiling, onTimeout: () {}),
      _deepLinkSettled.future.timeout(
        const Duration(seconds: LampSettings.deepLinkWaitSeconds),
        onTimeout: () {},
      ),
    ]);
  }

  Future<String?> trailId() async {
    try {
      return await _sdk?.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Builds the flat request body: everything the SDK delivered, verbatim,
  /// then the device-side fields on top.
  Future<Map<String, dynamic>> compose({
    required String locale,
    String? chimeToken,
  }) async {
    final body = <String, dynamic>{};
    if (_install != null) body.addAll(_install!);
    if (_reopen != null) {
      _reopen!.forEach((key, value) => body.putIfAbsent(key, () => value));
    }
    if (_deepLink != null) {
      _deepLink!.forEach((key, value) => body.putIfAbsent(key, () => value));
    }

    body['af_id'] = await trailId() ?? body['af_id'] ?? '';
    body['bundle_id'] = LampSettings.bundleId;
    body['os'] = 'iOS';
    body['store_id'] = LampSettings.platformStoreId;
    body['locale'] = locale;

    // Both keys are omitted together when the token is not ready — the host
    // distinguishes "no notifications" from an empty token.
    if (chimeToken != null &&
        chimeToken.isNotEmpty &&
        LampSettings.senderRef.isNotEmpty) {
      body['push_token'] = chimeToken;
      body['firebase_project_id'] = LampSettings.senderRef;
    }

    if (Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.authorized) {
          final id = await AppTrackingTransparency.getAdvertisingIdentifier();
          if (id.isNotEmpty && !id.startsWith('00000000-')) {
            body['sub_id_10'] = id;
          }
        }
      } catch (_) {}
    }

    hush(() => '[JL.TRAIL] body ${jsonEncode(body)}');
    return body;
  }

  void _settleAll() {
    if (!_installSettled.isCompleted) _installSettled.complete();
    if (!_deepLinkSettled.isCompleted) _deepLinkSettled.complete();
  }
}
