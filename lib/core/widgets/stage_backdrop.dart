import 'package:flutter/material.dart';

import '../app_assets.dart';
import '../theme/lantern_theme.dart';

/// Full-bleed carnival artwork, chosen by orientation.
///
/// Both variants are authored at the aspect ratio of real devices, so
/// [BoxFit.cover] trims only the extended dark margins and never the gilded
/// columns that frame the composition.
class StageBackdrop extends StatelessWidget {
  const StageBackdrop({super.key, required this.child, this.scrim = 0.35});

  final Widget child;

  /// Opacity of the darkening veil laid over the artwork. Content sits on the
  /// veil, not on the painting, which is what keeps text contrast predictable
  /// across the bright stage floor and the dark canopy.
  final double scrim;

  static String assetFor(Orientation orientation) =>
      orientation == Orientation.portrait
      ? AppAssets.stagePortrait
      : AppAssets.stageLandscape;

  /// Decodes the artwork ahead of time so the launch screen never flashes an
  /// empty frame on its first build.
  static Future<void> precache(BuildContext context) async {
    await Future.wait([
      precacheImage(const AssetImage(AppAssets.stagePortrait), context),
      precacheImage(const AssetImage(AppAssets.stageLandscape), context),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return OrientationBuilder(
      builder: (context, orientation) => Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            assetFor(orientation),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  t.canvas.withValues(alpha: scrim * 1.1),
                  t.canvas.withValues(alpha: scrim * 0.5),
                  t.canvas.withValues(alpha: scrim * 1.4),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
