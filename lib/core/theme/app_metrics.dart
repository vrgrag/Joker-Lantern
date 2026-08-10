import 'package:flutter/material.dart';

/// Spacing scale. Steps grow on a 4pt grid with a deliberate jump at [xl] so
/// that "related" and "separate" groups are unambiguous at a glance.
abstract final class Gap {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  static const hXs = SizedBox(width: xs);
  static const hSm = SizedBox(width: sm);
  static const hMd = SizedBox(width: md);
  static const hLg = SizedBox(width: lg);
  static const hXl = SizedBox(width: xl);

  static const vXs = SizedBox(height: xs);
  static const vSm = SizedBox(height: sm);
  static const vMd = SizedBox(height: md);
  static const vLg = SizedBox(height: lg);
  static const vXl = SizedBox(height: xl);
  static const vXxl = SizedBox(height: xxl);
}

abstract final class Radii {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const pill = 999.0;

  /// Size of the 45° corner cut on gilded panels — the shape signature that
  /// echoes the faceted glass of the lantern.
  static const facet = 18.0;
}

abstract final class Insets {
  /// Horizontal page margin. Content never touches the screen edge.
  static const page = EdgeInsets.symmetric(horizontal: Gap.xl);
  static const panel = EdgeInsets.all(Gap.lg);
  static const panelWide = EdgeInsets.symmetric(
    horizontal: Gap.xl,
    vertical: Gap.lg,
  );
}

abstract final class Motion {
  static const instant = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 220);
  static const normal = Duration(milliseconds: 340);
  static const slow = Duration(milliseconds: 520);

  /// Ambient loops: lantern flicker, drifting confetti.
  static const ambient = Duration(milliseconds: 4200);

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
}

/// Minimum tap target, per both Apple HIG (44pt) and Material (48dp).
abstract final class TouchTarget {
  static const min = 48.0;
}
