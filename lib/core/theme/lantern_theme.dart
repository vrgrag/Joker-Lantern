import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Semantic design tokens for Joker Lantern.
///
/// Widgets read tokens through `context.lantern` instead of touching
/// [AppPalette] directly, so the night and day themes stay interchangeable.
@immutable
class LanternTheme extends ThemeExtension<LanternTheme> {
  const LanternTheme({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.outline,
    required this.outlineStrong,
    required this.accent,
    required this.accentSoft,
    required this.accentContrast,
    required this.highlight,
    required this.textPrimary,
    required this.textSecondary,
    required this.textFaint,
    required this.success,
    required this.warning,
    required this.danger,
    required this.gildEdge,
    required this.stageWash,
    required this.glowVeil,
    required this.ambientShadow,
    required this.contactShadow,
  });

  /// Night theme — the default. A lantern only reads as a lantern in the dark.
  factory LanternTheme.night() => const LanternTheme(
    brightness: Brightness.dark,
    canvas: AppPalette.midnight,
    surface: AppPalette.plum,
    surfaceRaised: AppPalette.plumRaised,
    surfaceSunken: Color(0xFF0D050F),
    outline: Color(0x33E0AE4A),
    outlineStrong: Color(0x80E0AE4A),
    accent: AppPalette.gold,
    accentSoft: Color(0x1FE0AE4A),
    accentContrast: AppPalette.midnight,
    highlight: AppPalette.magenta,
    textPrimary: AppPalette.cream,
    textSecondary: AppPalette.creamMuted,
    textFaint: AppPalette.creamFaint,
    success: AppPalette.success,
    warning: AppPalette.warning,
    danger: AppPalette.danger,
    gildEdge: [AppPalette.goldBright, AppPalette.gold, AppPalette.goldDeep],
    stageWash: [AppPalette.plumHigh, AppPalette.plum, AppPalette.midnight],
    glowVeil: [Color(0x66FFB444), Color(0x00FFB444)],
    ambientShadow: Color(0x99000000),
    contactShadow: Color(0x59000000),
  );

  /// Day theme — warm playbill parchment, for bright environments.
  factory LanternTheme.day() => const LanternTheme(
    brightness: Brightness.light,
    canvas: AppPalette.parchment,
    surface: AppPalette.parchmentRaised,
    surfaceRaised: Colors.white,
    surfaceSunken: AppPalette.parchmentSunken,
    outline: Color(0x33714C12),
    outlineStrong: Color(0x80714C12),
    accent: Color(0xFF8A5A14),
    accentSoft: Color(0x1F8A5A14),
    accentContrast: AppPalette.parchmentRaised,
    highlight: Color(0xFF9C1B57),
    textPrimary: AppPalette.ink,
    textSecondary: AppPalette.inkMuted,
    textFaint: Color(0xFF9C8CA1),
    success: Color(0xFF2F7A54),
    warning: Color(0xFFA96A12),
    danger: Color(0xFF9E2C3C),
    gildEdge: [Color(0xFFC79A3E), Color(0xFF8A5A14), Color(0xFF6A4310)],
    stageWash: [Colors.white, AppPalette.parchment, AppPalette.parchmentSunken],
    glowVeil: [Color(0x33C77F1E), Color(0x00C77F1E)],
    ambientShadow: Color(0x1F3B2A16),
    contactShadow: Color(0x143B2A16),
  );

  final Brightness brightness;

  /// Page background, behind everything.
  final Color canvas;

  /// Default panel fill.
  final Color surface;

  /// Panel fill for elements that sit above another panel.
  final Color surfaceRaised;

  /// Recessed areas: track of a progress bar, empty slots, input wells.
  final Color surfaceSunken;

  final Color outline;
  final Color outlineStrong;

  /// Primary interactive colour — gold.
  final Color accent;

  /// Tinted fill for selected chips and accent backgrounds.
  final Color accentSoft;

  /// Readable foreground on top of [accent].
  final Color accentContrast;

  /// Secondary accent for emphasis that must not compete with gold.
  final Color highlight;

  final Color textPrimary;
  final Color textSecondary;
  final Color textFaint;

  final Color success;
  final Color warning;
  final Color danger;

  /// Three-stop ramp used for the signature gilded panel edge.
  final List<Color> gildEdge;

  /// Vertical wash used behind full-screen content.
  final List<Color> stageWash;

  /// Radial lantern-light falloff, opaque centre to transparent edge.
  final List<Color> glowVeil;

  final Color ambientShadow;
  final Color contactShadow;

  bool get isNight => brightness == Brightness.dark;

  /// Gradient for the 1px stroke that gilds every panel.
  LinearGradient get gildGradient => LinearGradient(
    colors: gildEdge,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  LinearGradient get stageGradient => LinearGradient(
    colors: stageWash,
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  RadialGradient get glowGradient => RadialGradient(colors: glowVeil);

  /// Shadow for panels resting on the canvas.
  List<BoxShadow> get panelShadow => [
    BoxShadow(color: ambientShadow, blurRadius: 32, offset: const Offset(0, 12)),
    BoxShadow(color: contactShadow, blurRadius: 6, offset: const Offset(0, 2)),
  ];

  /// Warm bloom emitted by lit elements. Absent in the day theme, where a glow
  /// on parchment reads as a smudge rather than as light.
  List<BoxShadow> glowShadow({double strength = 1}) => isNight
      ? [
          BoxShadow(
            color: AppPalette.glow.withValues(alpha: 0.28 * strength),
            blurRadius: 28 * strength,
            spreadRadius: 2 * strength,
          ),
        ]
      : const [];

  @override
  LanternTheme copyWith({
    Brightness? brightness,
    Color? canvas,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? outline,
    Color? outlineStrong,
    Color? accent,
    Color? accentSoft,
    Color? accentContrast,
    Color? highlight,
    Color? textPrimary,
    Color? textSecondary,
    Color? textFaint,
    Color? success,
    Color? warning,
    Color? danger,
    List<Color>? gildEdge,
    List<Color>? stageWash,
    List<Color>? glowVeil,
    Color? ambientShadow,
    Color? contactShadow,
  }) {
    return LanternTheme(
      brightness: brightness ?? this.brightness,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentContrast: accentContrast ?? this.accentContrast,
      highlight: highlight ?? this.highlight,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textFaint: textFaint ?? this.textFaint,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      gildEdge: gildEdge ?? this.gildEdge,
      stageWash: stageWash ?? this.stageWash,
      glowVeil: glowVeil ?? this.glowVeil,
      ambientShadow: ambientShadow ?? this.ambientShadow,
      contactShadow: contactShadow ?? this.contactShadow,
    );
  }

  @override
  LanternTheme lerp(covariant LanternTheme? other, double t) {
    if (other == null) return this;
    List<Color> lerpRamp(List<Color> a, List<Color> b) => [
      for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!,
    ];
    return LanternTheme(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineStrong: Color.lerp(outlineStrong, other.outlineStrong, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentContrast: Color.lerp(accentContrast, other.accentContrast, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textFaint: Color.lerp(textFaint, other.textFaint, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      gildEdge: lerpRamp(gildEdge, other.gildEdge),
      stageWash: lerpRamp(stageWash, other.stageWash),
      glowVeil: lerpRamp(glowVeil, other.glowVeil),
      ambientShadow: Color.lerp(ambientShadow, other.ambientShadow, t)!,
      contactShadow: Color.lerp(contactShadow, other.contactShadow, t)!,
    );
  }
}

extension LanternThemeAccess on BuildContext {
  LanternTheme get lantern => Theme.of(this).extension<LanternTheme>()!;
  TextTheme get texts => Theme.of(this).textTheme;
}
