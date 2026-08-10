import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/filament_progress.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/section_scaffold.dart';
import '../../catalog/application/catalog_providers.dart';
import '../application/learn_providers.dart';
import '../data/study_repository.dart';
import '../domain/scheduler.dart';
import 'review_screen.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final due = ref.watch(dueQueueProvider);
    final stats = ref.watch(studyStatsProvider).valueOrNull ?? StudyStats.empty;
    final total = ref.watch(allCardsProvider).length;

    return SectionScaffold(
      eyebrow: 'Remember what you read',
      title: 'Learn',
      lanternCluster: true,
      slivers: [
        SliverPadding(
          padding: Insets.page,
          sliver: SliverList.list(
            children: [
              _TodayPanel(dueCount: due.length, stats: stats),
              Gap.vLg,
              _ProgressPanel(stats: stats, total: total),
              Gap.vLg,
              const _HowItWorks(),
            ],
          ),
        ),
      ],
    );
  }
}

class _TodayPanel extends StatelessWidget {
  const _TodayPanel({required this.dueCount, required this.stats});

  final int dueCount;
  final StudyStats stats;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final nothingDue = dueCount == 0;

    return GildedPanel(
      padding: Insets.panelWide,
      glow: nothingDue ? 0 : 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nothingDue ? 'NOTHING DUE' : 'READY TO REVIEW',
            style: context.texts.labelSmall!.eyebrow.copyWith(color: t.accent),
          ),
          Gap.vSm,
          Text(
            nothingDue
                ? 'You are up to date'
                : '$dueCount ${dueCount == 1 ? 'card' : 'cards'}',
            style: context.texts.headlineMedium,
          ),
          Gap.vSm,
          Text(
            nothingDue
                ? 'Cards come back when you are about to forget them, so an '
                      'empty queue means the schedule is working. Save a few '
                      'more festivals to add cards to the deck.'
                : 'Roughly ${(dueCount * 0.2).ceil()} minutes. Reviewing a '
                      'little every day beats a long session once a week.',
            style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
          ),
          if (!nothingDue) ...[
            Gap.vLg,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(ReviewScreen.path),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start reviewing'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.stats, required this.total});

  final StudyStats stats;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final known = total == 0 ? 0.0 : stats.cardsKnown / total;

    return GildedPanel(
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR PROGRESS',
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: t.textFaint,
            ),
          ),
          Gap.vLg,
          FilamentProgress(
            value: known,
            label: '${stats.cardsKnown} of $total cards known',
          ),
          Gap.vXl,
          Row(
            children: [
              Expanded(
                child: _Stat(
                  value: '${stats.streakDays}',
                  label: stats.streakDays == 1 ? 'day streak' : 'day streak',
                ),
              ),
              Expanded(
                child: _Stat(
                  value: '${stats.reviewedToday}',
                  label: 'reviewed today',
                ),
              ),
              Expanded(
                child: _Stat(
                  value: stats.reviewedToday == 0
                      ? '—'
                      : '${(stats.accuracyToday * 100).round()}%',
                  label: 'recalled today',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: context.texts.headlineSmall!.tabular.copyWith(color: t.accent),
        ),
        Gap.vXs,
        Text(
          label,
          style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}

class _HowItWorks extends ConsumerWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final saved = ref.watch(savedFestivalsProvider).length;

    return GildedPanel(
      padding: Insets.panelWide,
      elevated: false,
      fill: t.surfaceSunken,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How the deck is built', style: context.texts.titleSmall),
          Gap.vSm,
          Text(
            'Cards are made from the festival pages themselves — the dates, '
            'what to wear, the rules that cause offence, and the phrases. '
            'Up to $newCardsPerDay new cards a day are introduced, starting '
            'with the ${saved > 0 ? '$saved festivals you saved' : 'festivals you save'} '
            'and then what is happening this month.',
            style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
          ),
          Gap.vMd,
          Text(
            'A card you recall easily comes back in ${Scheduler.maximumEase.toStringAsFixed(1)}× '
            'the previous gap; one you forget comes back in ten minutes.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ],
      ),
    );
  }
}
