import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/audio/sound_service.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../application/learn_providers.dart';
import '../domain/scheduler.dart';

/// One review session.
///
/// The queue is captured once on entry rather than watched, so grading a card
/// does not reshuffle the list under the user's hand mid-session.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  static const path = '/learn/review';

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final List<DueCard> _queue = [...ref.read(dueQueueProvider)];
  int _index = 0;
  bool _revealed = false;
  int _recalled = 0;

  bool get _finished => _index >= _queue.length;

  void _reveal() {
    ref.read(soundServiceProvider).reveal();
    setState(() => _revealed = true);
  }

  Future<void> _grade(Grade grade) async {
    ref.read(soundServiceProvider).click();
    final entry = _queue[_index];
    final next = Scheduler.review(entry.state, grade, DateTime.now());
    await ref.read(reviewControllerProvider).grade(entry, grade);
    if (!mounted) return;

    setState(() {
      if (grade == Grade.forgot) {
        // A card you just failed is worth seeing again before you close the
        // app, so it goes to the back of this session rather than waiting for
        // the next one.
        _queue.add(DueCard(entry.card, next));
      } else {
        _recalled++;
      }
      _index++;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        lightSource: const Alignment(0, -0.6),
        child: SafeArea(
          child: Padding(
            padding: Insets.page.copyWith(top: Gap.sm, bottom: Gap.xl),
            child: _queue.isEmpty
                ? const _NothingToDo()
                : _finished
                ? _Finished(reviewed: _queue.length, recalled: _recalled)
                : _Session(
                    entry: _queue[_index],
                    position: _index + 1,
                    total: _queue.length,
                    revealed: _revealed,
                    onReveal: _reveal,
                    onGrade: _grade,
                  ),
          ),
        ),
      ),
    );
  }
}

class _Session extends StatelessWidget {
  const _Session({
    required this.entry,
    required this.position,
    required this.total,
    required this.revealed,
    required this.onReveal,
    required this.onGrade,
  });

  final DueCard entry;
  final int position;
  final int total;
  final bool revealed;
  final VoidCallback onReveal;
  final ValueChanged<Grade> onGrade;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final card = entry.card;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.close_rounded),
              tooltip: 'End the session',
              style: IconButton.styleFrom(foregroundColor: t.textSecondary),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.pill),
                child: LinearProgressIndicator(
                  value: position / total,
                  minHeight: 4,
                  backgroundColor: t.surfaceSunken,
                ),
              ),
            ),
            Gap.hMd,
            Text(
              '$position/$total',
              style: context.texts.labelMedium!.tabular.copyWith(
                color: t.textSecondary,
              ),
            ),
          ],
        ),
        Gap.vXl,
        Expanded(
          child: SingleChildScrollView(
            child: GildedPanel(
              padding: Insets.panelWide,
              glow: revealed ? 0.5 : 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${card.kind.label} · ${card.festivalName}'.toUpperCase(),
                    style: context.texts.labelSmall!.eyebrow.copyWith(
                      color: t.accent,
                    ),
                  ),
                  Gap.vLg,
                  Text(card.prompt, style: context.texts.titleLarge),
                  if (revealed) ...[
                    Gap.vXl,
                    Container(
                      height: 1,
                      decoration: BoxDecoration(gradient: t.gildGradient),
                    ),
                    Gap.vXl,
                    Text(card.answer, style: context.texts.bodyLarge),
                    if (card.hint != null) ...[
                      Gap.vMd,
                      Text(
                        card.hint!,
                        style: context.texts.bodyMedium!.copyWith(
                          color: t.accent,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
        Gap.vXl,
        if (!revealed)
          FilledButton(
            onPressed: onReveal,
            child: const Text('Show the answer'),
          )
        else
          _GradeButtons(state: entry.state, onGrade: onGrade),
      ],
    );
  }
}

/// The four honesty buttons, each labelled with when the card will return.
class _GradeButtons extends StatelessWidget {
  const _GradeButtons({required this.state, required this.onGrade});

  final ReviewState state;
  final ValueChanged<Grade> onGrade;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final now = DateTime.now();

    return Row(
      children: [
        for (final grade in Grade.values) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: () => onGrade(grade),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: Gap.md),
                foregroundColor: grade == Grade.forgot ? t.danger : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(grade.label, style: context.texts.labelMedium),
                  Gap.vXs,
                  Text(
                    Scheduler.previewLabel(state, grade, now),
                    style: context.texts.labelSmall!.copyWith(
                      color: t.textFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (grade != Grade.values.last) Gap.hSm,
        ],
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.reviewed, required this.recalled});

  final int reviewed;
  final int recalled;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final percent = reviewed == 0 ? 0 : (recalled / reviewed * 100).round();

    return Center(
      child: GildedPanel(
        padding: Insets.panelWide,
        glow: 0.6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SESSION COMPLETE',
              style: context.texts.labelSmall!.eyebrow.copyWith(
                color: t.accent,
              ),
            ),
            Gap.vSm,
            Text('$reviewed reviewed', style: context.texts.headlineMedium),
            Gap.vSm,
            Text(
              'You recalled $recalled of them, $percent per cent. The ones you '
              'missed will come back shortly; the rest are scheduled further '
              'out.',
              style: context.texts.bodyMedium!.copyWith(
                color: t.textSecondary,
              ),
            ),
            Gap.vXl,
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NothingToDo extends StatelessWidget {
  const _NothingToDo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GildedPanel(
        padding: Insets.panelWide,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nothing is due', style: context.texts.titleMedium),
            Gap.vSm,
            Text(
              'Every card you have started is scheduled for a later day.',
              style: context.texts.bodySmall,
            ),
            Gap.vLg,
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Back'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
