import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Measures whether an install came from a paid campaign (non-organic) or
/// direct App Store discovery (organic). Read-only: no URLs are loaded
/// and no routing decisions are made here.
///
/// Call [start] once from [main], fire-and-forget. The method never throws
/// and never blocks start-up — it runs entirely in the background.
class AttributionService {
  AttributionService._();

  static const _devKey = '8HP4M9aQ7yYEy5yDf3uEyX';
  static const _appId = '6797943090';

  static AppsflyerSdk? _sdk;

  /// Initialises the attribution pipeline.
  ///
  /// Order of operations:
  ///   1. Wait for the first rendered frame so the app is visible before any
  ///      system dialog appears.
  ///   2. Request ATT authorisation on iOS 14+ (skipped if already answered).
  ///   3. Initialise the AppsFlyer SDK and register the conversion callback.
  static Future<void> start() async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      await _requestTrackingIfNeeded();

      final sdk = AppsflyerSdk(
        AppsFlyerOptions(
          afDevKey: _devKey,
          appId: _appId,
          showDebug: kDebugMode,
          timeToWaitForATTUserAuthorization: 5,
        ),
      );
      _sdk = sdk;

      sdk.onInstallConversionData(_onConversionData);

      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: false,
        registerOnDeepLinkingCallback: false,
      );
    } catch (error) {
      assert(() {
        debugPrint('[Attribution] init failed: $error');
        return true;
      }());
    }
  }

  static Future<void> _requestTrackingIfNeeded() async {
    if (!Platform.isIOS) return;
    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status != TrackingStatus.notDetermined) return;
    // Brief pause so the app UI is fully drawn before the system sheet appears.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    await AppTrackingTransparency.requestTrackingAuthorization();
  }

  static void _onConversionData(dynamic raw) {
    assert(() {
      final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      final inner = map['payload'];
      final data = inner is Map
          ? Map<String, dynamic>.from(inner)
          : map;
      final afStatus = data['af_status'] ?? 'unknown';
      final mediaSource = data['media_source'] ?? '—';
      debugPrint('[Attribution] af_status=$afStatus  media_source=$mediaSource');
      return true;
    }());
  }

  /// Returns the AppsFlyer UID for this device, or null if the SDK has not
  /// been initialised yet or the call fails.
  static Future<String?> appsFlyerUID() async {
    try {
      return await _sdk?.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }
}
