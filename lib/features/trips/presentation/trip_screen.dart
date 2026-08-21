import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../../catalog/presentation/festival_screen.dart';
import '../../catalog/presentation/phrases_screen.dart';
import '../../catalog/presentation/widgets/month_strip.dart';
import '../application/trips_providers.dart';
import '../domain/trip_plan.dart';

class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, required this.id});

  final int id;

  static String pathFor(int id) => '/trips/$id';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final trip = ref.watch(tripPlanProvider(id));

    if (trip == null) {
      return Scaffold(
        backgroundColor: t.canvas,
        body: StageBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: Insets.page,
                child: GildedPanel(
                  padding: Insets.panelWide,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This trip is gone', style: context.texts.titleMedium),
                      Gap.vSm,
                      Text(
                        'It was deleted, or the link points at a trip that was '
                        'never on this device.',
                        style: context.texts.bodySmall,
                      ),
                      Gap.vLg,
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: () => context.go('/trips'),
                          child: const Text('Back to trips'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final items = ref.watch(checklistProvider(id)).valueOrNull ?? const [];

    return Scaffold(
      backgroundColor: t.canvas,
      extendBody: true,
      body: StageBackground(
        lightSource: const Alignment(0, -0.8),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: Insets.page.copyWith(top: Gap.sm),
                sliver: SliverToBoxAdapter(child: _Header(trip: trip)),
              ),
              SliverPadding(
                padding: Insets.page,
                sliver: SliverList.list(
                  children: [
                    Gap.vLg,
                    _Countdown(trip: trip),
                    Gap.vXl,
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'CHECKLIST',
                            style: context.texts.labelSmall!.eyebrow.copyWith(
                              color: t.accent,
                            ),
                          ),
                        ),
                        Text(
                          '${trip.itemsDone} of ${trip.itemsTotal} done',
                          style: context.texts.labelMedium!.copyWith(
                            color: t.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Gap.vMd,
                  ],
                ),
              ),
              SliverPadding(
                padding: Insets.page,
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _ChecklistRow(item: items[index]),
                ),
              ),
              SliverPadding(
                padding: Insets.page.copyWith(top: Gap.md),
                sliver: SliverToBoxAdapter(
                  child: _AddItem(tripId: id, nextPosition: items.length),
                ),
              ),
              SliverPadding(
                padding: Insets.page.copyWith(top: Gap.xxl),
                sliver: SliverToBoxAdapter(child: _Notes(trip: trip)),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 128)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.trip});

  final TripPlan trip;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: const Text(
          'The checklist and notes go with it. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref.read(tripsRepositoryProvider).deleteTrip(trip.id);
    if (context.mounted) context.go('/trips');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Back to trips',
              style: IconButton.styleFrom(foregroundColor: t.textSecondary),
            ),
            const Spacer(),
            if (trip.festival != null) ...[
              if (trip.festival!.phrases.isNotEmpty)
                IconButton(
                  onPressed: () => context.push(
                    PhrasesScreen.pathFor(trip.festival!.id),
                  ),
                  icon: const Icon(Icons.translate_rounded),
                  tooltip: 'Phrase pocket',
                  style: IconButton.styleFrom(foregroundColor: t.textSecondary),
                ),
              IconButton(
                onPressed: () =>
                    context.push(FestivalScreen.pathFor(trip.festival!.id)),
                icon: const Icon(Icons.menu_book_rounded),
                tooltip: 'Open the festival guide',
                style: IconButton.styleFrom(foregroundColor: t.textSecondary),
              ),
            ],
            IconButton(
              onPressed: () => _confirmDelete(context, ref),
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Delete this trip',
              style: IconButton.styleFrom(foregroundColor: t.textSecondary),
            ),
          ],
        ),
        Gap.vMd,
        Text(trip.title, style: context.texts.displaySmall),
        Gap.vSm,
        Text(
          trip.festival?.place ?? 'Festival no longer in the guide',
          style: context.texts.titleSmall!.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.trip});

  final TripPlan trip;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final now = DateTime.now();

    return GildedPanel(
      padding: Insets.panelWide,
      glow: trip.isUnderway(now) ? 0.7 : 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trip.countdownLabel(now),
            style: context.texts.headlineMedium!.copyWith(color: t.accent),
          ),
          Gap.vSm,
          Text(
            '${trip.startDate.day} ${monthName(trip.startDate.month)} '
            '${trip.startDate.year} · '
            '${trip.nights} ${trip.nights == 1 ? 'night' : 'nights'}',
            style: context.texts.bodyMedium!.copyWith(color: t.textSecondary),
          ),
          if (trip.festival != null) ...[
            Gap.vLg,
            MonthStrip(months: trip.festival!.months),
          ],
        ],
      ),
    );
  }
}

class _ChecklistRow extends ConsumerWidget {
  const _ChecklistRow({required this.item});

  final ChecklistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: Gap.lg),
          child: Icon(Icons.delete_outline_rounded, color: t.danger),
        ),
      ),
      onDismissed: (_) =>
          ref.read(tripsRepositoryProvider).deleteItem(item.id),
      child: CheckboxListTile(
        value: item.done,
        onChanged: (value) => ref
            .read(tripsRepositoryProvider)
            .setItemDone(item.id, value ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text(
          item.label,
          style: context.texts.bodyMedium!.copyWith(
            color: item.done ? t.textFaint : t.textPrimary,
            decoration: item.done ? TextDecoration.lineThrough : null,
            decorationColor: t.textFaint,
          ),
        ),
      ),
    );
  }
}

class _AddItem extends ConsumerStatefulWidget {
  const _AddItem({required this.tripId, required this.nextPosition});

  final int tripId;
  final int nextPosition;

  @override
  ConsumerState<_AddItem> createState() => _AddItemState();
}

class _AddItemState extends ConsumerState<_AddItem> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final label = _controller.text.trim();
    if (label.isEmpty) return;
    _controller.clear();
    await ref
        .read(tripsRepositoryProvider)
        .addItem(widget.tripId, label, widget.nextPosition);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            onSubmitted: (_) => _submit(),
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Add something to do',
              isDense: true,
            ),
          ),
        ),
        Gap.hSm,
        IconButton.filledTonal(
          onPressed: _submit,
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Add to the checklist',
        ),
      ],
    );
  }
}

class _Notes extends ConsumerStatefulWidget {
  const _Notes({required this.trip});

  final TripPlan trip;

  @override
  ConsumerState<_Notes> createState() => _NotesState();
}

class _NotesState extends ConsumerState<_Notes> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.trip.notes,
  );

  @override
  void dispose() {
    // Written on the way out rather than on every keystroke: notes are long
    // and a write per character would be a write per frame.
    ref
        .read(tripsRepositoryProvider)
        .updateNotes(widget.trip.id, _controller.text);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NOTES',
          style: context.texts.labelSmall!.eyebrow.copyWith(color: t.accent),
        ),
        Gap.vMd,
        TextField(
          controller: _controller,
          maxLines: null,
          minLines: 4,
          decoration: const InputDecoration(
            hintText: 'Flight numbers, who you are meeting, what to book',
          ),
        ),
      ],
    );
  }
}
