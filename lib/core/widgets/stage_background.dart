import 'package:flutter/material.dart';

import '../app_assets.dart';
import '../theme/lantern_theme.dart';

/// Full-bleed backdrop shared by every screen: a vertical wash plus a warm
/// pool of lantern light. [lightSource] is expressed in alignment coordinates
/// so a screen can move the light toward whatever it wants the eye to find.
class StageBackground extends StatelessWidget {
  const StageBackground({
    super.key,
    required this.child,
    this.lightSource = const Alignment(0, -0.55),
    this.lightRadius = 0.9,
    this.lightStrength = 1,
    this.lanternCluster = false,
  });

  final Widget child;
  final Alignment lightSource;
  final double lightRadius;
  final double lightStrength;

  /// Whether to scatter the same handful of jester lanterns evenly across
  /// the whole canvas, behind the content. Identical everywhere it is used,
  /// so the theme reads as one consistent backdrop rather than a
  /// per-screen decoration or a single corner accent.
  final bool lanternCluster;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: t.stageGradient),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: lightSource,
            radius: lightRadius,
            colors: [
              t.glowVeil.first.withValues(
                alpha: t.glowVeil.first.a * lightStrength,
              ),
              t.glowVeil.last,
            ],
          ),
        ),
        child: !lanternCluster
            ? child
            : Stack(
                children: [
                  Positioned.fill(child: _LanternField(night: t.isNight)),
                  child,
                ],
              ),
      ),
    );
  }
}

class _LanternSpot {
  const _LanternSpot(this.asset, this.top, this.left, this.size, this.angle);

  /// Fractions of the available height/width, so the spread scales with the
  /// device instead of a handful of lanterns huddling in one corner.
  final String asset;
  final double top;
  final double left;
  final double size;
  final double angle;
}

/// A handful of jester lanterns scattered evenly across the whole backdrop,
/// non-interactive and held at a whisper of opacity — present throughout the
/// screen rather than accented in any one spot.
class _LanternField extends StatelessWidget {
  const _LanternField({required this.night});

  final bool night;

  static const _spots = [
    _LanternSpot(AppAssets.lanternFestivals, 0.07, 0.72, 92, -0.06),
    _LanternSpot(AppAssets.lanternLearn, 0.04, 0.08, 78, 0.08),
    _LanternSpot(AppAssets.lanternTrips, 0.32, -0.03, 88, 0.05),
    _LanternSpot(AppAssets.lanternYou, 0.38, 0.84, 84, -0.04),
    _LanternSpot(AppAssets.lanternFestivals, 0.62, 0.14, 96, 0.05),
    _LanternSpot(AppAssets.lanternLearn, 0.7, 0.68, 108, -0.05),
    _LanternSpot(AppAssets.lanternYou, 0.9, 0.02, 90, 0.06),
    _LanternSpot(AppAssets.lanternTrips, 0.92, 0.6, 100, -0.03),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRect(
        child: Opacity(
          opacity: night ? 0.1 : 0.065,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  for (final spot in _spots)
                    Positioned(
                      top: constraints.maxHeight * spot.top,
                      left: constraints.maxWidth * spot.left,
                      child: Transform.rotate(
                        angle: spot.angle,
                        child: Image.asset(
                          spot.asset,
                          height: spot.size,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
