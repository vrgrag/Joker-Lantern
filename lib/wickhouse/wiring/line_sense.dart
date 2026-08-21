import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Two-stage connectivity check.
///
/// [hasLink] is the cheap one and answers immediately; [canReach] actually
/// resolves a name. Callers must consult [hasLink] first — resolving while the
/// radio is off blocks for seconds, which is long enough for a WebView to paint
/// its own error page.
class LineSense {
  static const List<String> _anchors = ['dns.google', 'www.wikipedia.org'];
  static const Duration _lookupCeiling = Duration(milliseconds: 3400);

  final Connectivity _connectivity = Connectivity();

  Future<bool> hasLink() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      // A failing platform channel must not be read as "offline" — let the
      // resolve attempt decide instead.
      return true;
    }
  }

  Future<bool> canReach() async {
    for (final anchor in _anchors) {
      try {
        final records = await InternetAddress.lookup(
          anchor,
        ).timeout(_lookupCeiling);
        if (records.isNotEmpty && records.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }
    return false;
  }

  Stream<List<ConnectivityResult>> get shifts =>
      _connectivity.onConnectivityChanged;
}
