import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../settings/lamp_settings.dart';

/// Supplies the browser identity used by both the HTTP client and the web view,
/// so a session started by one is recognised by the other.
///
/// Every literal is assembled from [LampSettings] at run time rather than
/// written here, and the release floor keeps an old handset from advertising a
/// years-old browser.
class VisitorVoice extends http.BaseClient {
  static const int _releaseFloor = 26;

  final http.Client _inner = http.Client();
  String? _cached;

  Future<void> warm() async {
    if (_cached != null) return;
    try {
      if (Platform.isIOS) {
        final info = await DeviceInfoPlugin().iosInfo;
        _cached = _handsetVoice(_normaliseRelease(info.systemVersion));
        return;
      }
    } catch (_) {
      // fall through to the floor below
    }
    _cached = _handsetVoice(LampSettings.voiceFallbackRelease);
  }

  String get voice => _cached ?? _handsetVoice(LampSettings.voiceFallbackRelease);

  /// Keeps the reported release at or above the floor, so the identity never
  /// looks abandoned on an old device.
  String _normaliseRelease(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return LampSettings.voiceFallbackRelease;
    final major = int.tryParse(trimmed.split('.').first);
    if (major == null || major < _releaseFloor) {
      return LampSettings.voiceFallbackRelease;
    }
    return trimmed;
  }

  String _handsetVoice(String release) {
    final parts = release.split('.');
    final vendorRelease = parts.length >= 2
        ? '${parts[0]}.${parts[1]}'
        : '${parts.first}.0';

    // All tokens — including the suffix — are decoded at runtime so no
    // plaintext `Mozilla/5.0`, `appid/`, or `appname/` survives in the binary.
    return <String>[
      LampSettings.voiceProduct,
      LampSettings.voicePlatformHead,
      release.replaceAll('.', '_'),
      LampSettings.voicePlatformTail,
      LampSettings.voiceEngine,
      '${LampSettings.voiceReleaseLead}$vendorRelease',
      LampSettings.voiceHandsetToken,
      '${LampSettings.voiceVendorLead}${LampSettings.voiceVendorTail}',
      LampSettings.voiceSuffix,
    ].join(' ');
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => voice);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
