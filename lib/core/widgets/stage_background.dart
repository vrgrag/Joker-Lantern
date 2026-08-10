import 'package:flutter/material.dart';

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
  });

  final Widget child;
  final Alignment lightSource;
  final double lightRadius;
  final double lightStrength;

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
        child: child,
      ),
    );
  }
}
