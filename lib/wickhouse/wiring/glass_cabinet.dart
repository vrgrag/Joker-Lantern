import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../cloak/lamp_models.dart';
import '../settings/lamp_settings.dart';

/// Everything the remote-content path needs to remember between launches.
///
/// Plain flags live in preferences; the address itself lives in the keychain.
class GlassCabinet {
  static const _routeKey = 'jl.wick.route';
  static const _expiryKey = 'jl.wick.expiry';
  static const _storedAtKey = 'jl.wick.stored_at';
  static const _inviteAfterKey = 'jl.wick.invite.after';
  static const _chimeAllowedKey = 'jl.wick.chime.allowed';
  static const _chimeRefusedKey = 'jl.wick.chime.os_refused';

  static const _addressKey = 'jl.wick.vault.address';
  static const _waitingKey = 'jl.wick.vault.waiting';

  final FlutterSecureStorage _keychain = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  SharedPreferences? _prefs;

  Future<void> open() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _store {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('GlassCabinet.open() must run before use');
    }
    return prefs;
  }

  // ── Route ────────────────────────────────────────────────────────────────
  LampRoute get route => LampRoute.parse(_store.getString(_routeKey));

  Future<void> settleRoute(LampRoute value) =>
      _store.setString(_routeKey, value.stored);

  // ── Remembered address ───────────────────────────────────────────────────
  Future<String?> readAddress() async {
    try {
      final value = await _keychain.read(key: _addressKey);
      return (value?.isEmpty ?? true) ? null : value;
    } catch (_) {
      return null;
    }
  }

  Future<void> keepAddress(String address, {int? expiresAt}) async {
    try {
      await _keychain.write(key: _addressKey, value: address);
    } catch (_) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _store.setInt(_storedAtKey, now);
    if (expiresAt != null) {
      await _store.setInt(_expiryKey, expiresAt);
    } else {
      await _store.remove(_expiryKey);
    }
  }

  /// True when the remembered address may no longer be used.
  ///
  /// Two independent limits apply: whatever the host told us, and a local
  /// ceiling so an address from a long-forgotten response cannot live in the
  /// keychain forever.
  bool get addressStale {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final expiry = _store.getInt(_expiryKey);
    if (expiry != null && expiry > 0 && now >= expiry) return true;

    final storedAt = _store.getInt(_storedAtKey);
    if (storedAt == null) return false;
    final ceiling = LampSettings.savedUrlMaxAgeDays * 86400;
    return now - storedAt >= ceiling;
  }

  // ── One-shot address handed over by a notification ───────────────────────
  Future<void> parkWaiting(String address) async {
    try {
      await _keychain.write(key: _waitingKey, value: address);
    } catch (_) {}
  }

  Future<String?> takeWaiting() async {
    try {
      final value = await _keychain.read(key: _waitingKey);
      if (value == null || value.isEmpty) return null;
      await _keychain.delete(key: _waitingKey);
      return value;
    } catch (_) {
      return null;
    }
  }

  // ── Notification consent ─────────────────────────────────────────────────
  bool get chimeAllowed => _store.getBool(_chimeAllowedKey) ?? false;

  Future<void> setChimeAllowed(bool value) =>
      _store.setBool(_chimeAllowedKey, value);

  bool get chimeRefusedBySystem => _store.getBool(_chimeRefusedKey) ?? false;

  Future<void> markChimeRefusedBySystem() =>
      _store.setBool(_chimeRefusedKey, true);

  /// The invitation is offered again only after the snooze lapses, and never
  /// once the system itself has refused.
  bool get shouldOfferChime {
    if (chimeAllowed || chimeRefusedBySystem) return false;
    final after = _store.getInt(_inviteAfterKey);
    if (after == null) return true;
    return DateTime.now().millisecondsSinceEpoch ~/ 1000 >= after;
  }

  Future<void> snoozeChime() {
    final until =
        DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        LampSettings.inviteSnoozeSeconds;
    return _store.setInt(_inviteAfterKey, until);
  }
}
