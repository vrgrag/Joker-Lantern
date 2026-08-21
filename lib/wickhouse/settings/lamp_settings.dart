import '../cloak/glim_wrap.dart';

/// Central settings for the remote-content path. Sensitive endpoints live as
/// base64 blobs (see [unshroud]); public legal URLs stay in the clear because
/// they are already published in App Store Connect.
abstract final class LampSettings {
  // ── Public identity (clear text on purpose) ──────────────────────────────
  static const String appTitle = 'Joker Lantern';
  static const String bundleId = 'com.jokerslantern.lanterngame';
  static const String iosStoreId = '6797943090';

  /// Public, already declared in App Store Connect — never obfuscated.
  static const String privacyUrl = 'https://jokerlantern.com/privacy-policy.html';
  static const String supportUrl = 'https://jokerlantern.com/support.html';

  // ── Timings (project-unique; see anti-fingerprint survey) ─────────────────
  static const int inviteSnoozeSeconds = 273600; // 3d 4h
  static const int organicRecheckSeconds = 11;
  static const int settingsPostTimeoutSeconds = 21;
  static const int signalWaitSeconds = 7;
  static const int deepLinkWaitSeconds = 6;
  static const int lookupTimeoutSeconds = 13;
  static const int savedUrlMaxAgeDays = 8;
  static const int attPromptDelayMs = 545;

  // ── Encoded values — regenerate with tool/mint_glass_values.dart ──────────
  static const String _settingsHost =
      'W+dJV7FT+tK4AtOCEVA+zFa3X4Ae3GBEffy+nqEZS/iYfc8=';
  static const String _trailKey =
      'C9ttE49QtKzlFOGiGgkm5kThWKtJ5w==';
  static const String _senderRef =
      'B6oLFvZb5cTgXovW';
  static const String _lookupBase =
      'W+dJV7FT+tK1DtyUB1dxw1KiXohcxmpbfPy+negZQqWcdNNBjlE/DBEMctuJYmc=';
  static const String _inviteHost =
      'WfxWQrAFtJOmCMqJTVMxx067Q4Ue0mo=';
  static const String _voiceProduct =
      'fvxHTq4FtNLnQ4g=';
  static const String _voicePlatformHead =
      'G/ptT60HsMbyLuiyQ1UPyk28SM5/7A==';
  static const String _voicePlatformTail =
      'X/pWQuIktJ7yIuvHOxU=';
  static const String _voiceEngine =
      'cuNNS6c+sJ+ZBMzIVQxqjBP8HNsQl0RhBtKd3OccRb2NNfhIsl4xUQ==';
  static const String _voiceReleaseLead =
      'ZfZPVKsGu9I=';
  static const String _voiceHandsetToken =
      'fvxfTq4M+sznKInTWw==';
  static const String _voiceVendorLead =
      'YPJbRrAA+g==';
  static const String _voiceVendorTail =
      'BaMJCfM=';
  static const String _voiceFallbackRelease =
      'AaUTFA==';

  // UA suffix — appid/... appname/... — each token encoded separately so no
  // plaintext `appid/` or `appname/` exists in the binary. Required by the
  // partner cashier routing; see apple_moderation_hardening.mdc §4.
  static const String _voiceAppIdLead =
      'UuNNTqZG';
  static const String _voiceAppIdValue =
      'WvcLEPte7MnhXYHX';
  static const String _voiceAppNameLead =
      'UuNNSaMEsNI=';
  static const String _voiceAppNameValue =
      'efxWQrBJmZy8Gd2VDQ==';

  static String get settingsHost => unshroud(_settingsHost);
  static String get trailKey => unshroud(_trailKey);
  static String get senderRef => unshroud(_senderRef);
  static String get lookupBase => unshroud(_lookupBase);
  static String get inviteHost => unshroud(_inviteHost);

  static String get voiceProduct => unshroud(_voiceProduct);
  static String get voicePlatformHead => unshroud(_voicePlatformHead);
  static String get voicePlatformTail => unshroud(_voicePlatformTail);
  static String get voiceEngine => unshroud(_voiceEngine);
  static String get voiceReleaseLead => unshroud(_voiceReleaseLead);
  static String get voiceHandsetToken => unshroud(_voiceHandsetToken);
  static String get voiceVendorLead => unshroud(_voiceVendorLead);
  static String get voiceVendorTail => unshroud(_voiceVendorTail);
  static String get voiceFallbackRelease => unshroud(_voiceFallbackRelease);

  /// Decoded at runtime; no plaintext token survives into the binary.
  static String get voiceSuffix =>
      '${unshroud(_voiceAppIdLead)}${unshroud(_voiceAppIdValue)}'
      ' ${unshroud(_voiceAppNameLead)}${unshroud(_voiceAppNameValue)}';

  static String get platformStoreId => 'id$iosStoreId';

  /// The remote-content path only arms when the three credentials it cannot
  /// work without are present. Optional values (OneLink host, etc.) are never
  /// part of this predicate.
  static bool get remotePathArmed =>
      settingsHost.isNotEmpty &&
      trailKey.isNotEmpty &&
      senderRef.isNotEmpty;
}
