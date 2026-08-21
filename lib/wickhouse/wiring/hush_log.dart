import 'package:flutter/foundation.dart';

/// Debug-only trace.
///
/// The message is built inside a closure that only runs under `assert`, so
/// neither the call nor its string literals survive into a release build.
void hush(String Function() build) {
  assert(() {
    debugPrint(build());
    return true;
  }());
}
