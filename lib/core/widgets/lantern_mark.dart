import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/lantern_theme.dart';

/// The brand lantern with a slow, shallow flicker.
///
/// The animation is intentionally subtle and pauses when the platform reports
/// a reduced-motion preference, so it never becomes a distraction.
class LanternMark extends StatefulWidget {
  const LanternMark({
    super.key,
    this.size = 120,
    this.asset = 'assets/brand/lantern.webp',
    this.animate = true,
  });

  final double size;
  final String asset;
  final bool animate;

  @override
  State<LanternMark> createState() => _LanternMarkState();
}

class _LanternMarkState extends State<LanternMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flicker = AnimationController(
    vsync: this,
    duration: Motion.ambient,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shouldRun = widget.animate && !reduceMotion;
    if (shouldRun && !_flicker.isAnimating) {
      _flicker.repeat(reverse: true);
    } else if (!shouldRun && _flicker.isAnimating) {
      _flicker.stop();
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return AnimatedBuilder(
      animation: _flicker,
      builder: (context, child) {
        final pulse = Curves.easeInOut.transform(_flicker.value);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (t.isNight)
                Container(
                  width: widget.size * (0.86 + pulse * 0.08),
                  height: widget.size * (0.86 + pulse * 0.08),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        t.glowVeil.first.withValues(alpha: 0.30 + pulse * 0.12),
                        t.glowVeil.last,
                      ],
                    ),
                  ),
                ),
              child!,
            ],
          ),
        );
      },
      child: Image.asset(
        widget.asset,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
