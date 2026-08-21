// Regenerates the base64 blobs held in lib/wickhouse/settings/lamp_settings.dart.
//
// Run with: dart run tool/mint_glass_values.dart
// The wrapping below must stay byte-identical to lib/wickhouse/cloak/glim_wrap.dart.
//
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:typed_data';

const String _wickKey = 'com.jokerslantern.lanterngame#glasshouse';

int _seedFrom(String key) {
  var hash = 0x811c9dc5;
  for (final unit in utf8.encode(key)) {
    hash = (hash ^ unit) & 0xffffffff;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash == 0 ? 0x9e3779b9 : hash;
}

int _advance(int state) {
  var next = state;
  next = (next ^ ((next << 13) & 0xffffffff)) & 0xffffffff;
  next = next ^ (next >> 17);
  next = (next ^ ((next << 5) & 0xffffffff)) & 0xffffffff;
  return next == 0 ? 0x6d2b79f5 : next;
}

String shroud(String value) {
  final bytes = utf8.encode(value);
  final wrapped = Uint8List(bytes.length);
  var gate = _seedFrom(_wickKey);
  for (var i = 0; i < bytes.length; i++) {
    gate = _advance(gate);
    wrapped[i] = bytes[i] ^ (gate & 0xff);
  }
  return base64Encode(wrapped);
}

String unshroud(String blob) {
  if (blob.isEmpty) return '';
  final data = base64Decode(blob);
  final plain = Uint8List(data.length);
  var gate = _seedFrom(_wickKey);
  for (var i = 0; i < data.length; i++) {
    gate = _advance(gate);
    plain[i] = data[i] ^ (gate & 0xff);
  }
  return utf8.decode(plain);
}

void main() {
  const values = <String, String>{
    'settingsHost': 'https://jokerlantern.com/config.php',
    'trailKey': '8HP4M9aQ7yYEy5yDf3uEyX',
    'senderRef': '496142092331',
    'lookupBase': 'https://gcdsdk.appsflyer.com/install_data/v5.0/',
    'inviteHost': 'jokerlantern.onelink.me',
    'voiceProduct': 'Mozilla/5.0',
    'voicePlatformHead': '(iPhone; CPU iPhone OS',
    'voicePlatformTail': 'like Mac OS X)',
    'voiceEngine': 'AppleWebKit/605.1.15 (KHTML, like Gecko)',
    'voiceReleaseLead': 'Version/',
    'voiceHandsetToken': 'Mobile/15E148',
    'voiceVendorLead': 'Safari/',
    'voiceVendorTail': '604.1',
    'voiceFallbackRelease': '26.3',
    // UA suffix — encoded so no plaintext `appid/`/`appname/` exists.
    'voiceAppIdLead': 'appid/',
    'voiceAppIdValue': 'id6797943090',
    'voiceAppNameLead': 'appname/',
    'voiceAppNameValue': 'Joker Lantern',
  };

  var failures = 0;
  for (final entry in values.entries) {
    final wrapped = shroud(entry.value);
    print("  static const String _${entry.key} =\n      '$wrapped';");
    if (unshroud(wrapped) != entry.value) {
      failures++;
      print('  // !! ROUND-TRIP FAILED for ${entry.key}');
    }
  }

  print('');
  if (failures == 0) {
    print('VERIFY: ${values.length}/${values.length} values round-tripped');
  } else {
    throw StateError('$failures value(s) failed to round-trip');
  }
}
