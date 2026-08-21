import 'dart:convert';
import 'dart:typed_data';

/// Keying material for values that ship as base64 in the bundle.
///
/// Derived from the bundle identifier so the same blob cannot be lifted into
/// another build and still decode.
const String _wickKey = 'com.jokerslantern.lanterngame#glasshouse';

/// FNV-1a over the key, used purely to seed the counter below.
int _seedFrom(String key) {
  var hash = 0x811c9dc5;
  for (final unit in utf8.encode(key)) {
    hash = (hash ^ unit) & 0xffffffff;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash == 0 ? 0x9e3779b9 : hash;
}

/// One pass of xorshift32 — a published generator, not a bespoke construction.
int _advance(int state) {
  var next = state;
  next = (next ^ ((next << 13) & 0xffffffff)) & 0xffffffff;
  next = next ^ (next >> 17);
  next = (next ^ ((next << 5) & 0xffffffff)) & 0xffffffff;
  return next == 0 ? 0x6d2b79f5 : next;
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
