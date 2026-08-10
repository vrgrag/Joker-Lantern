import 'package:flutter/material.dart';

import '../core/theme/app_metrics.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import '../core/theme/faceted_border.dart';
import '../core/theme/lantern_theme.dart';
import '../core/widgets/gilded_panel.dart';
import '../core/widgets/lantern_mark.dart';
import '../core/widgets/marquee_heading.dart';
import '../core/widgets/stage_background.dart';

/// Temporary review surface for the visual language. It ships with the repo
/// only until the real navigation lands and is not reachable from the product.
class DesignSystemGallery extends StatefulWidget {
  const DesignSystemGallery({super.key, this.initialNight = true});

  final bool initialNight;

  @override
  State<DesignSystemGallery> createState() => _DesignSystemGalleryState();
}

class _DesignSystemGalleryState extends State<DesignSystemGallery> {
  late bool _night = widget.initialNight;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _night ? AppTheme.night() : AppTheme.day(),
      child: Builder(
        builder: (context) {
          final t = context.lantern;
          return Scaffold(
            backgroundColor: t.canvas,
            body: StageBackground(
              child: SafeArea(
                child: ListView(
                  padding: Insets.page.add(
                    const EdgeInsets.only(top: Gap.xl, bottom: Gap.xxxl),
                  ),
                  children: [
                    _Header(
                      night: _night,
                      onToggle: (v) => setState(() => _night = v),
                    ),
                    Gap.vXl,
                    const _TypeSpecimen(),
                    Gap.vXl,
                    const _PanelSpecimen(),
                    Gap.vXl,
                    const _ControlSpecimen(),
                    Gap.vXl,
                    const _ColorSpecimen(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.night, required this.onToggle});

  final bool night;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const LanternMark(size: 84),
            Gap.hLg,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DESIGN SYSTEM',
                    style: context.texts.labelSmall!.eyebrow.copyWith(
                      color: t.accent,
                    ),
                  ),
                  Gap.vXs,
                  Text('Joker Lantern', style: context.texts.displaySmall),
                ],
              ),
            ),
          ],
        ),
        Gap.vLg,
        GildedPanel(
          facets: Facets.crown,
          child: Row(
            children: [
              Icon(
                night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                color: t.accent,
              ),
              Gap.hMd,
              Expanded(
                child: Text(
                  night ? 'Night — default theme' : 'Day — parchment theme',
                  style: context.texts.titleMedium,
                ),
              ),
              Switch(value: night, onChanged: onToggle),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypeSpecimen extends StatelessWidget {
  const _TypeSpecimen();

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final t = context.lantern;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MarqueeHeading(eyebrow: 'Foundations', title: 'Typography'),
        Gap.vLg,
        Text('Venice Carnival', style: texts.displayMedium),
        Text('Festival of Lights', style: texts.headlineMedium),
        Gap.vSm,
        Text(
          'Playfair Display carries the marquee. Inter carries everything that '
          'has to be read at length or at small sizes.',
          style: texts.bodyMedium,
        ),
        Gap.vSm,
        Text(
          '17 FEB — 04 MAR  ·  ITALY',
          style: texts.labelSmall!.eyebrow.tabular.copyWith(color: t.accent),
        ),
      ],
    );
  }
}

class _PanelSpecimen extends StatelessWidget {
  const _PanelSpecimen();

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MarqueeHeading(eyebrow: 'Surfaces', title: 'Faceted panels'),
        Gap.vLg,
        GildedPanel(
          glow: 0.7,
          padding: Insets.panelWide,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Diagonal facets', style: context.texts.titleLarge),
              Gap.vXs,
              Text(
                'The default panel. Two opposite corners are cut at 45°, which '
                'gives the card a direction and echoes the lantern glass.',
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
        Gap.vMd,
        Row(
          children: [
            Expanded(
              child: GildedPanel(
                facets: Facets.crown,
                fill: t.surfaceRaised,
                child: Text('Crown', style: context.texts.titleMedium),
              ),
            ),
            Gap.hMd,
            Expanded(
              child: GildedPanel(
                facets: Facets.all,
                fill: t.surfaceRaised,
                child: Text('Octagon', style: context.texts.titleMedium),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ControlSpecimen extends StatefulWidget {
  const _ControlSpecimen();

  @override
  State<_ControlSpecimen> createState() => _ControlSpecimenState();
}

class _ControlSpecimenState extends State<_ControlSpecimen> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MarqueeHeading(eyebrow: 'Controls', title: 'Actions'),
        Gap.vLg,
        Wrap(
          spacing: Gap.md,
          runSpacing: Gap.md,
          children: [
            FilledButton(onPressed: () {}, child: const Text('Start review')),
            OutlinedButton(onPressed: () {}, child: const Text('Add to trip')),
            TextButton(onPressed: () {}, child: const Text('Learn more')),
          ],
        ),
        Gap.vLg,
        Wrap(
          spacing: Gap.sm,
          children: [
            for (final (i, label) in ['All', 'Lights', 'Masks', 'Parades'].indexed)
              ChoiceChip(
                label: Text(label),
                selected: _selected == i,
                onSelected: (_) => setState(() => _selected = i),
              ),
          ],
        ),
        Gap.vLg,
        const TextField(
          decoration: InputDecoration(
            hintText: 'Search festivals, countries, months',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        Gap.vLg,
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: LinearProgressIndicator(
            value: 0.62,
            minHeight: 8,
            backgroundColor: t.surfaceSunken,
          ),
        ),
      ],
    );
  }
}

class _ColorSpecimen extends StatelessWidget {
  const _ColorSpecimen();

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final swatches = <String, Color>{
      'canvas': t.canvas,
      'surface': t.surface,
      'raised': t.surfaceRaised,
      'sunken': t.surfaceSunken,
      'accent': t.accent,
      'highlight': t.highlight,
      'success': t.success,
      'warning': t.warning,
      'danger': t.danger,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MarqueeHeading(eyebrow: 'Foundations', title: 'Colour roles'),
        Gap.vLg,
        Wrap(
          spacing: Gap.md,
          runSpacing: Gap.md,
          children: [
            for (final entry in swatches.entries)
              SizedBox(
                width: 92,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 56,
                      decoration: ShapeDecoration(
                        color: entry.value,
                        shape: FacetedBorder(
                          radius: Radii.md,
                          facet: 12,
                          side: BorderSide(color: t.outline),
                        ),
                      ),
                    ),
                    Gap.vXs,
                    Text(entry.key, style: context.texts.labelMedium),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
