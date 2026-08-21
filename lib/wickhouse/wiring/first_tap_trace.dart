import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads the address captured natively when a notification launched a terminated
/// app.
///
/// The scene callback writes it to user defaults under the same name with the
/// `flutter.` prefix the preferences plugin uses, which is how the two sides
/// meet. It is one-shot: reading it clears it.
class FirstTapTrace {
  static const String key = 'jl_first_tap';

  static Future<String?> take() async {
    if (!Platform.isIOS) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      // The value may have been written after this isolate loaded its cache.
      await prefs.reload();
      final value = prefs.getString(key)?.trim();
      if (value == null || value.isEmpty) return null;
      await prefs.remove(key);
      return value;
    } catch (_) {
      return null;
    }
  }
}
