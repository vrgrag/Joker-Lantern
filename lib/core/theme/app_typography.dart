import 'package:flutter/material.dart';

/// Type system: Playfair Display for anything that acts as a marquee,
/// Inter for anything that has to be read at length or at small sizes.
///
/// Both families are bundled as assets — no runtime font download — so text
/// renders identically with the device offline.
abstract final class AppFonts {
  static const display = 'PlayfairDisplay';
  static const text = 'Inter';
}

abstract final class AppTypography {
  static TextTheme resolve(Color primary, Color secondary) {
    TextStyle display(double size, double height, FontWeight weight) =>
        TextStyle(
          fontFamily: AppFonts.display,
          fontSize: size,
          height: height / size,
          fontWeight: weight,
          color: primary,
        );

    TextStyle text(
      double size,
      double height,
      FontWeight weight, {
      Color? color,
      double letterSpacing = 0,
    }) => TextStyle(
      fontFamily: AppFonts.text,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      color: color ?? primary,
    );

    return TextTheme(
      displayLarge: display(44, 50, FontWeight.w700),
      displayMedium: display(36, 42, FontWeight.w700),
      displaySmall: display(30, 36, FontWeight.w600),
      headlineLarge: display(26, 32, FontWeight.w600),
      headlineMedium: display(22, 28, FontWeight.w600),
      headlineSmall: display(19, 25, FontWeight.w600),
      titleLarge: text(18, 24, FontWeight.w600),
      titleMedium: text(16, 22, FontWeight.w600),
      titleSmall: text(14, 20, FontWeight.w600),
      bodyLarge: text(16, 25, FontWeight.w400),
      bodyMedium: text(14, 22, FontWeight.w400),
      bodySmall: text(13, 20, FontWeight.w400, color: secondary),
      labelLarge: text(14, 18, FontWeight.w600, letterSpacing: 0.2),
      labelMedium: text(12, 16, FontWeight.w600, letterSpacing: 0.4),
      labelSmall: text(11, 14, FontWeight.w600, letterSpacing: 1.4),
    );
  }
}

extension MarqueeTextStyles on TextStyle {
  /// Wide-tracked uppercase treatment used for section eyebrows — the
  /// typographic equivalent of a carnival playbill.
  TextStyle get eyebrow =>
      copyWith(letterSpacing: 1.6, fontWeight: FontWeight.w600);

  /// Lining figures with tabular spacing, for stats that must not jitter as
  /// their value changes.
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
