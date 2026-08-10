import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/faceted_border.dart';
import '../theme/lantern_theme.dart';

/// The primary surface of the app: a faceted panel drawn with a gradient
/// gold hairline instead of a flat border, so edges catch the light the way
/// the filigree does in the artwork.
class GildedPanel extends StatelessWidget {
  const GildedPanel({
    super.key,
    required this.child,
    this.padding = Insets.panel,
    this.facets = Facets.diagonal,
    this.radius = Radii.lg,
    this.facet = Radii.facet,
    this.fill,
    this.borderWidth = 1,
    this.elevated = true,
    this.glow = 0,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Facets facets;
  final double radius;
  final double facet;
  final Color? fill;
  final double borderWidth;

  /// Whether the panel casts an ambient shadow onto the canvas.
  final bool elevated;

  /// Strength of the warm bloom around the panel, 0 to 1. Reserved for
  /// elements that are conceptually "lit".
  final double glow;

  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final shape = FacetedBorder(radius: radius, facet: facet, facets: facets);

    Widget panel = CustomPaint(
      painter: _GildedPainter(
        shape: shape,
        fill: fill ?? t.surface,
        stroke: t.gildGradient,
        strokeWidth: borderWidth,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          splashColor: t.accentSoft,
          highlightColor: t.accentSoft,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (elevated || glow > 0) {
      panel = DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: [
            if (elevated) ...t.panelShadow,
            if (glow > 0) ...t.glowShadow(strength: glow),
          ],
        ),
        child: panel,
      );
    }

    return semanticLabel == null
        ? panel
        : Semantics(label: semanticLabel, container: true, child: panel);
  }
}

class _GildedPainter extends CustomPainter {
  const _GildedPainter({
    required this.shape,
    required this.fill,
    required this.stroke,
    required this.strokeWidth,
  });

  final FacetedBorder shape;
  final Color fill;
  final Gradient stroke;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect);

    canvas.drawPath(path, Paint()..color = fill);

    if (strokeWidth <= 0) return;
    canvas.drawPath(
      shape.getOuterPath(rect.deflate(strokeWidth / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = stroke.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GildedPainter old) =>
      old.fill != fill || old.stroke != stroke || old.strokeWidth != strokeWidth;
}
