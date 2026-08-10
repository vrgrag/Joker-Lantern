import 'package:flutter/material.dart';

import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/lantern_theme.dart';
import '../../../../core/widgets/gilded_panel.dart';
import '../../domain/festival.dart';

/// A titled block of the festival page, separated by a gold rule.
class FestivalSection extends StatelessWidget {
  const FestivalSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Padding(
      padding: const EdgeInsets.only(top: Gap.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title.toUpperCase(),
                style: context.texts.labelSmall!.eyebrow.copyWith(
                  color: t.accent,
                ),
              ),
              Gap.hMd,
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(gradient: t.gildGradient),
                ),
              ),
            ],
          ),
          Gap.vLg,
          child,
        ],
      ),
    );
  }
}

/// A label with a value beneath it, for the facts panel.
class FactColumn extends StatelessWidget {
  const FactColumn({
    super.key,
    required this.label,
    required this.value,
    this.detail,
  });

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: context.texts.labelSmall!.eyebrow.copyWith(color: t.textFaint),
        ),
        Gap.vXs,
        Text(value, style: context.texts.titleSmall),
        if (detail != null) ...[
          Gap.vXs,
          Text(
            detail!,
            style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
          ),
        ],
      ],
    );
  }
}

class BulletList extends StatelessWidget {
  const BulletList({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7, right: Gap.md),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: t.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(item, style: context.texts.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Etiquette, with the rules that cause offence marked apart from the rules
/// that merely help.
class EtiquetteList extends StatelessWidget {
  const EtiquetteList({super.key, required this.rules});

  final List<Etiquette> rules;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      children: [
        for (final rule in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: Gap.md),
                  child: Icon(
                    rule.warning
                        ? Icons.priority_high_rounded
                        : Icons.check_rounded,
                    size: 18,
                    color: rule.warning ? t.warning : t.success,
                  ),
                ),
                Expanded(
                  child: Semantics(
                    label: rule.warning
                        ? 'Important: ${rule.advice}'
                        : rule.advice,
                    excludeSemantics: true,
                    child: Text(rule.advice, style: context.texts.bodyMedium),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class BudgetPanel extends StatelessWidget {
  const BudgetPanel({super.key, required this.budget});

  final Budget budget;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '\$${budget.dailyLowUsd}\u2013${budget.dailyHighUsd}',
                style: context.texts.headlineSmall!.tabular.copyWith(
                  color: t.accent,
                ),
              ),
              Gap.hSm,
              Text(
                'a day',
                style: context.texts.bodySmall!.copyWith(
                  color: t.textSecondary,
                ),
              ),
            ],
          ),
          Gap.vSm,
          Text(
            'On the ground, excluding flights.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
          Gap.vMd,
          Text(budget.note, style: context.texts.bodyMedium),
        ],
      ),
    );
  }
}

/// Phrases with the sound written out, for someone who does not read the
/// script and has to say it out loud in a crowd.
class PhraseList extends StatelessWidget {
  const PhraseList({super.key, required this.phrases});

  final List<Phrase> phrases;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      children: [
        for (final phrase in phrases)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: GildedPanel(
              elevated: false,
              fill: t.surfaceSunken,
              padding: const EdgeInsets.symmetric(
                horizontal: Gap.lg,
                vertical: Gap.md,
              ),
              semanticLabel:
                  '${phrase.text}, said ${phrase.pronunciation}, '
                  'means ${phrase.meaning}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(phrase.text, style: context.texts.titleMedium),
                  Gap.vXs,
                  Text(
                    phrase.pronunciation,
                    style: context.texts.bodySmall!.copyWith(
                      color: t.accent,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  Gap.vXs,
                  Text(
                    phrase.meaning,
                    style: context.texts.bodyMedium!.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
