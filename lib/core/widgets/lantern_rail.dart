import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/app_palette.dart';
import '../theme/faceted_border.dart';
import '../theme/lantern_theme.dart';

class RailDestination {
  const RailDestination({
    required this.icon,
    required this.label,
    required this.tooltip,
  });

  final IconData icon;
  final String label;

  /// Sentence describing what the section is for. Surfaced as the accessibility
  /// hint and as a long-press tooltip.
  final String tooltip;
}

/// Section switcher for the app shell.
///
/// Instead of a full-width tab bar, the sections hang on a gilded rail and the
/// active one is lifted out of it into a lit medallion. The metaphor is the
/// lantern itself: only one is burning at a time, the rest are dimmed.
class LanternRail extends StatelessWidget {
  const LanternRail({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<RailDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const double barHeight = 62;
  static const double medallionSize = 58;

  /// How far the medallion sits above the rail. Chosen so the part of it that
  /// dips into the rail clears the active label underneath.
  static const double _lift = 36;

  double get _height => barHeight + _lift;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : Motion.normal;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.lg),
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slot = constraints.maxWidth / destinations.length;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: barHeight,
                  child: _Rail(
                    destinations: destinations,
                    currentIndex: currentIndex,
                    onSelect: onSelect,
                    duration: duration,
                  ),
                ),
                AnimatedPositioned(
                  duration: duration,
                  curve: Motion.emphasized,
                  left: slot * currentIndex + (slot - medallionSize) / 2,
                  top: 0,
                  width: medallionSize,
                  height: medallionSize,
                  child: IgnorePointer(
                    child: _Medallion(
                      icon: destinations[currentIndex].icon,
                      accent: t.accent,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.duration,
  });

  final List<RailDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    const shape = FacetedBorder(
      radius: Radii.xl,
      facet: Radii.facet,
      facets: Facets.all,
    );

    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: t.panelShadow),
      child: CustomPaint(
        painter: _RailPainter(fill: t.surface, edge: t.gildGradient),
        child: Row(
          children: [
            for (final (index, destination) in destinations.indexed)
              Expanded(
                child: _RailSlot(
                  destination: destination,
                  selected: index == currentIndex,
                  duration: duration,
                  onTap: () => onSelect(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailSlot extends StatelessWidget {
  const _RailSlot({
    required this.destination,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final RailDestination destination;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    // `excludeSemantics` collapses the icon, label and tooltip into a single
    // node, and `onTap` here is what makes that node activatable by a screen
    // reader — without it the slot would be announced but not tappable.
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      selected: selected,
      label: destination.label,
      hint: destination.tooltip,
      onTap: onTap,
      child: Tooltip(
        message: destination.tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: LanternRail.barHeight * 0.7,
          splashColor: t.accentSoft,
          highlightColor: t.accentSoft,
          child: SizedBox(
            height: LanternRail.barHeight,
            child: AnimatedSwitcher(
              duration: duration,
              // The selected icon is drawn in the medallion above the rail, so
              // the slot itself carries the label instead — pinned to the
              // bottom, clear of the medallion.
              child: selected
                  ? Align(
                      key: const ValueKey(true),
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: Gap.md),
                        child: Text(
                          destination.label,
                          style: context.texts.labelMedium!.copyWith(
                            color: t.accent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                  : Icon(
                      destination.icon,
                      key: const ValueKey(false),
                      color: t.textFaint,
                      size: 24,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The lit lantern head: a gold ring around a warm core, lifted clear of the
/// rail so the active section is legible at a glance.
class _Medallion extends StatelessWidget {
  const _Medallion({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: t.isNight
              ? const [AppPalette.goldBright, AppPalette.gold, AppPalette.goldDeep]
              : t.gildEdge,
        ),
        boxShadow: [...t.panelShadow, ...t.glowShadow(strength: 1.2)],
      ),
      child: Center(
        child: Icon(icon, color: t.accentContrast, size: 26),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter({required this.fill, required this.edge});

  final Color fill;
  final Gradient edge;

  static const _shape = FacetedBorder(
    radius: Radii.xl,
    facet: Radii.facet,
    facets: Facets.all,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(_shape.getOuterPath(rect), Paint()..color = fill);
    canvas.drawPath(
      _shape.getOuterPath(rect.deflate(0.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = edge.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RailPainter old) => old.fill != fill;
}
