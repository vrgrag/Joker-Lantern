import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_metrics.dart';
import 'app_typography.dart';
import 'faceted_border.dart';
import 'lantern_theme.dart';

abstract final class AppTheme {
  static ThemeData night() => _build(LanternTheme.night());

  static ThemeData day() => _build(LanternTheme.day());

  static ThemeData _build(LanternTheme t) {
    final texts = AppTypography.resolve(t.textPrimary, t.textSecondary);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: t.accent,
          brightness: t.brightness,
        ).copyWith(
          surface: t.surface,
          onSurface: t.textPrimary,
          primary: t.accent,
          onPrimary: t.accentContrast,
          secondary: t.highlight,
          error: t.danger,
          outline: t.outlineStrong,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: t.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.canvas,
      canvasColor: t.canvas,
      textTheme: texts,
      fontFamily: AppFonts.text,
      extensions: [t],
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: texts.headlineSmall,
        iconTheme: IconThemeData(color: t.textPrimary),
        systemOverlayStyle: t.isNight
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      dividerTheme: DividerThemeData(
        color: t.outline,
        thickness: 1,
        space: Gap.xl,
      ),
      iconTheme: IconThemeData(color: t.textSecondary, size: 22),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: t.accentContrast,
          minimumSize: const Size(0, TouchTarget.min),
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          textStyle: texts.labelLarge,
          shape: const FacetedBorder(radius: Radii.md, facet: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.accent,
          minimumSize: const Size(0, TouchTarget.min),
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          textStyle: texts.labelLarge,
          side: BorderSide(color: t.outlineStrong),
          shape: const FacetedBorder(radius: Radii.md, facet: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accent,
          minimumSize: const Size(0, TouchTarget.min),
          textStyle: texts.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceRaised,
        selectedColor: t.accentSoft,
        side: BorderSide(color: t.outline),
        labelStyle: texts.labelMedium!,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceSunken,
        hintStyle: texts.bodyMedium!.copyWith(color: t.textFaint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: t.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: t.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: t.accent, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accentContrast : t.textFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accent : t.surfaceSunken,
        ),
        trackOutlineColor: WidgetStateProperty.all(t.outline),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: t.accent,
        inactiveTrackColor: t.surfaceSunken,
        thumbColor: t.accent,
        overlayColor: t.accentSoft,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.accent,
        linearTrackColor: t.surfaceSunken,
        circularTrackColor: t.surfaceSunken,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.surfaceRaised,
        contentTextStyle: texts.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: const FacetedBorder(radius: Radii.md, facet: 12),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: const FacetedBorder(
          radius: Radii.xl,
          facet: Radii.facet,
          facets: Facets.crown,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: texts.headlineSmall,
        contentTextStyle: texts.bodyMedium,
        shape: const FacetedBorder(radius: Radii.lg, facet: Radii.facet),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.textSecondary,
        textColor: t.textPrimary,
        titleTextStyle: texts.titleMedium,
        subtitleTextStyle: texts.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(color: t.outline),
        ),
        textStyle: texts.bodySmall,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
