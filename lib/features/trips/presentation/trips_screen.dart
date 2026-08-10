import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/audio/sound_service.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/section_scaffold.dart';
import '../application/trips_providers.dart';
import '../domain/trip_plan.dart';
import 'new_trip_screen.dart';
import 'trip_screen.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcoming = ref.watch(upcomingTripsProvider);
    final past = ref.watch(pastTripsProvider);

    return SectionScaffold(
      eyebrow: 'Plan and pack',
      title: 'Trips',
      lanternCluster: true,
      actions: [
        IconButton.filledTonal(
          onPressed: () {
            ref.read(soundServiceProvider).click();
            context.push(NewTripScreen.path);
          },
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Plan a new trip',
        ),
      ],
      slivers: [
        if (upcoming.isEmpty && past.isEmpty)
          const SliverToBoxAdapter(child: _NoTrips())
        else ...[
          if (upcoming.isNotEmpty) ...[
            const _Heading('Coming up'),
            _TripList(trips: upcoming),
          ],
          if (past.isNotEmpty) ...[
            const _Heading('Been there'),
            _TripList(trips: past),
          ],
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: Insets.page.copyWith(top: Gap.lg, bottom: Gap.md),
      sliver: SliverToBoxAdapter(
        child: Text(
          title.toUpperCase(),
          style: context.texts.labelSmall!.eyebrow.copyWith(
            color: context.lantern.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TripList extends StatelessWidget {
  const _TripList({required this.trips});

  final List<TripPlan> trips;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: Insets.page,
      sliver: SliverList.separated(
        itemCount: trips.length,
        separatorBuilder: (_, _) => Gap.vMd,
        itemBuilder: (context, index) => _TripCard(trip: trips[index]),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final TripPlan trip;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final now = DateTime.now();
    final soon = !trip.isPast(now) && trip.daysUntil(now) <= 30;

    return GildedPanel(
      onTap: () => context.push(TripScreen.pathFor(trip.id)),
      padding: Insets.panelWide,
      glow: soon ? 0.4 : 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  trip.countdownLabel(now).toUpperCase(),
                  style: context.texts.labelSmall!.eyebrow.copyWith(
                    color: trip.isPast(now) ? t.textFaint : t.accent,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${trip.itemsDone}/${trip.itemsTotal}',
                style: context.texts.labelMedium!.tabular.copyWith(
                  color: t.textSecondary,
                ),
              ),
            ],
          ),
          Gap.vSm,
          Text(
            trip.title,
            style: context.texts.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.vXs,
          Text(
            trip.festival?.place ?? 'Festival no longer in the guide',
            style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
          ),
          Gap.vLg,
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: LinearProgressIndicator(
              value: trip.packedFraction,
              minHeight: 4,
              backgroundColor: t.surfaceSunken,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoTrips extends ConsumerWidget {
  const _NoTrips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return Padding(
      padding: Insets.page,
      child: GildedPanel(
        padding: Insets.panelWide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No trips planned yet', style: context.texts.titleMedium),
            Gap.vSm,
            Text(
              'A trip pins a festival to a date and gives you a checklist built '
              'from that festival\'s own page — when to book, what to pack, '
              'what it costs, which phrases to learn.',
              style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
            ),
            Gap.vLg,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  ref.read(soundServiceProvider).click();
                  context.push(NewTripScreen.path);
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Plan a trip'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
