import 'package:flutter/services.dart';

/// Central place for the app's orientation rules.
///
/// The product is a one-handed reading and planning tool and stays in
/// portrait. The launch screen is the exception: it is authored for both
/// orientations, so it lifts the lock while it is on screen and restores it
/// on the way out.
abstract final class OrientationPolicy {
  static const _portrait = [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ];

  static Future<void> allowAll() =>
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);

  static Future<void> portraitOnly() =>
      SystemChrome.setPreferredOrientations(_portrait);
}
