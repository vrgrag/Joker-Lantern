import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../catalog/application/catalog_providers.dart';
import '../data/trips_repository.dart';
import '../domain/trip_plan.dart';

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => TripsRepository(ref.watch(appDatabaseProvider)),
);

final tripRowsProvider = StreamProvider<List<Trip>>(
  (ref) => ref.watch(tripsRepositoryProvider).watchTrips(),
);

final checklistCountsProvider = StreamProvider<Map<int, (int, int)>>(
  (ref) => ref.watch(tripsRepositoryProvider).watchChecklistCounts(),
);

/// Trips joined to their festivals and checklist progress, soonest first.
final tripPlansProvider = Provider<List<TripPlan>>((ref) {
  final rows = ref.watch(tripRowsProvider).valueOrNull ?? const [];
  final counts = ref.watch(checklistCountsProvider).valueOrNull ?? const {};
  final catalog = ref.watch(catalogProvider);

  return [
    for (final row in rows)
      TripPlan(
        id: row.id,
        title: row.title,
        startDate: row.startDate,
        nights: row.nights,
        notes: row.notes,
        festival: catalog.byId(row.festivalId),
        itemsTotal: counts[row.id]?.$1 ?? 0,
        itemsDone: counts[row.id]?.$2 ?? 0,
      ),
  ];
});

/// Trips that have not finished yet, which is what the section leads with.
final upcomingTripsProvider = Provider<List<TripPlan>>((ref) {
  final now = DateTime.now();
  return ref.watch(tripPlansProvider).where((t) => !t.isPast(now)).toList();
});

final pastTripsProvider = Provider<List<TripPlan>>((ref) {
  final now = DateTime.now();
  return ref.watch(tripPlansProvider).where((t) => t.isPast(now)).toList();
});

final tripPlanProvider = Provider.family<TripPlan?, int>((ref, id) {
  for (final plan in ref.watch(tripPlansProvider)) {
    if (plan.id == id) return plan;
  }
  return null;
});

final checklistProvider = StreamProvider.family<List<ChecklistItem>, int>(
  (ref, tripId) => ref.watch(tripsRepositoryProvider).watchChecklist(tripId),
);
