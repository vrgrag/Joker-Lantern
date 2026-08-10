import 'package:flutter/material.dart';

import '../app_assets.dart';
import '../theme/app_metrics.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import '../theme/lantern_theme.dart';

/// The Joker Lantern wordmark.
///
/// The name is set in live type rather than shipped as a bitmap: it stays
/// crisp at every scale, adds nothing to the bundle, and can be read by
/// screen readers.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.scale = 1,
    this.showEmblem = true,
    this.alignment = CrossAxisAlignment.center,
  });

  /// Multiplier over the base lockup metrics.
  final double scale;

  final bool showEmblem;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Semantics(
      label: 'Joker Lantern',
      header: true,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: alignment,
          children: [
            if (showEmblem) ...[
              Image.asset(
                AppAssets.emblem,
                width: 168 * scale,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              SizedBox(height: Gap.md * scale),
            ],
            _GildedText('JOKER', size: 46 * scale, tracking: 8 * scale),
            SizedBox(height: 2 * scale),
            _Rule(width: 200 * scale, color: t.accent),
            SizedBox(height: 4 * scale),
            _GildedText('LANTERN', size: 30 * scale, tracking: 11 * scale),
          ],
        ),
      ),
    );
  }
}

/// Display type filled with the brand's gold ramp instead of a flat colour,
/// so the wordmark reads as struck metal rather than as coloured text.
class _GildedText extends StatelessWidget {
  const _GildedText(this.text, {required this.size, required this.tracking});

  final String text;
  final double size;
  final double tracking;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: tracking,
      height: 1.05,
      color: Colors.white,
      shadows: [
        BoxShadow(
          color: AppPalette.crimsonDeep.withValues(alpha: 0.7),
          blurRadius: size * 0.32,
          offset: Offset(0, size * 0.05),
        ),
      ],
    );

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppPalette.goldBright,
          AppPalette.gold,
          AppPalette.goldDeep,
          AppPalette.gold,
        ],
        stops: [0.0, 0.42, 0.68, 1.0],
      ).createShader(bounds),
      // The trailing letter-space would otherwise push the word off centre.
      child: Padding(
        padding: EdgeInsets.only(left: tracking),
        child: Text(text, style: style, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Thin gold rule with a diamond at its centre — the divider motif used
/// between the two halves of the wordmark.
class _Rule extends StatelessWidget {
  const _Rule({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget line(bool flip) => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: flip ? Alignment.centerRight : Alignment.centerLeft,
            end: flip ? Alignment.centerLeft : Alignment.centerRight,
            colors: [color.withValues(alpha: 0), color],
          ),
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: Row(
        children: [
          line(false),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(width: 5, height: 5, color: color),
            ),
          ),
          line(true),
        ],
      ),
    );
  }
}
