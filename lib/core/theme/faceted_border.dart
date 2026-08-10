import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Which corners of a panel get cut at 45°.
enum Facets {
  /// Every corner cut — used for standalone emblems and badges.
  all,

  /// Top-left and bottom-right. The default: it gives the panel a direction
  /// without making it look like a generic octagon.
  diagonal,

  /// Only the top two corners, echoing a lantern's tapered crown.
  crown,

  none,
}

/// The shape signature of the app: a rounded rectangle whose selected corners
/// are chamfered instead of rounded, mirroring the faceted glass panels of the
/// lantern in the artwork.
class FacetedBorder extends OutlinedBorder {
  const FacetedBorder({
    super.side = BorderSide.none,
    this.radius = 20,
    this.facet = 18,
    this.facets = Facets.diagonal,
  });

  /// Corner radius applied to corners that are not chamfered.
  final double radius;

  /// Length of the 45° cut along each edge of a chamfered corner.
  final double facet;

  final Facets facets;

  bool _isCut(_Corner corner) => switch (facets) {
    Facets.all => true,
    Facets.none => false,
    Facets.diagonal =>
      corner == _Corner.topLeft || corner == _Corner.bottomRight,
    Facets.crown => corner == _Corner.topLeft || corner == _Corner.topRight,
  };

  Path _buildPath(Rect rect) {
    // Never let the decorations exceed half the shortest side, otherwise
    // adjacent corners overlap and the path self-intersects on small panels.
    final limit = math.min(rect.width, rect.height) / 2;
    final r = math.min(radius, limit);
    final f = math.min(facet, limit);

    final path = Path()
      ..moveTo(rect.left + (_isCut(_Corner.topLeft) ? f : r), rect.top);

    // Top edge → top-right corner.
    path.lineTo(rect.right - (_isCut(_Corner.topRight) ? f : r), rect.top);
    if (_isCut(_Corner.topRight)) {
      path.lineTo(rect.right, rect.top + f);
    } else {
      path.arcToPoint(
        Offset(rect.right, rect.top + r),
        radius: Radius.circular(r),
      );
    }

    // Right edge → bottom-right corner.
    path.lineTo(rect.right, rect.bottom - (_isCut(_Corner.bottomRight) ? f : r));
    if (_isCut(_Corner.bottomRight)) {
      path.lineTo(rect.right - f, rect.bottom);
    } else {
      path.arcToPoint(
        Offset(rect.right - r, rect.bottom),
        radius: Radius.circular(r),
      );
    }

    // Bottom edge → bottom-left corner.
    path.lineTo(rect.left + (_isCut(_Corner.bottomLeft) ? f : r), rect.bottom);
    if (_isCut(_Corner.bottomLeft)) {
      path.lineTo(rect.left, rect.bottom - f);
    } else {
      path.arcToPoint(
        Offset(rect.left, rect.bottom - r),
        radius: Radius.circular(r),
      );
    }

    // Left edge → top-left corner.
    path.lineTo(rect.left, rect.top + (_isCut(_Corner.topLeft) ? f : r));
    if (_isCut(_Corner.topLeft)) {
      path.lineTo(rect.left + f, rect.top);
    } else {
      path.arcToPoint(
        Offset(rect.left + r, rect.top),
        radius: Radius.circular(r),
      );
    }

    return path..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      _buildPath(rect.deflate(side.strokeOffset / 2)),
      side.toPaint(),
    );
  }

  @override
  FacetedBorder copyWith({
    BorderSide? side,
    double? radius,
    double? facet,
    Facets? facets,
  }) => FacetedBorder(
    side: side ?? this.side,
    radius: radius ?? this.radius,
    facet: facet ?? this.facet,
    facets: facets ?? this.facets,
  );

  @override
  ShapeBorder scale(double t) =>
      FacetedBorder(side: side.scale(t), radius: radius * t, facet: facet * t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is FacetedBorder && a.facets == facets) {
      return FacetedBorder(
        side: BorderSide.lerp(a.side, side, t),
        radius: lerpDouble(a.radius, radius, t),
        facet: lerpDouble(a.facet, facet, t),
        facets: facets,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is FacetedBorder && b.facets == facets) {
      return FacetedBorder(
        side: BorderSide.lerp(side, b.side, t),
        radius: lerpDouble(radius, b.radius, t),
        facet: lerpDouble(facet, b.facet, t),
        facets: facets,
      );
    }
    return super.lerpTo(b, t);
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;

  @override
  bool operator ==(Object other) =>
      other is FacetedBorder &&
      other.side == side &&
      other.radius == radius &&
      other.facet == facet &&
      other.facets == facets;

  @override
  int get hashCode => Object.hash(side, radius, facet, facets);
}

enum _Corner { topLeft, topRight, bottomRight, bottomLeft }
