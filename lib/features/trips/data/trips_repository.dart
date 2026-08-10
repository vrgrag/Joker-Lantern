import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class TripsRepository {
  const TripsRepository(this._db);

  final AppDatabase _db;

  Stream<List<Trip>> watchTrips() =>
      (_db.select(_db.trips)..orderBy([(t) => OrderingTerm.asc(t.startDate)]))
          .watch();

  Stream<Trip?> watchTrip(int id) =>
      (_db.select(_db.trips)..where((t) => t.id.equals(id)))
          .watchSingleOrNull();

  Stream<List<ChecklistItem>> watchChecklist(int tripId) =>
      (_db.select(_db.checklistItems)
            ..where((t) => t.tripId.equals(tripId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .watch();

  /// Counts for every trip in one query, so the list does not open a stream
  /// per row.
  Stream<Map<int, (int total, int done)>> watchChecklistCounts() =>
      _db.select(_db.checklistItems).watch().map((rows) {
        final counts = <int, (int, int)>{};
        for (final row in rows) {
          final current = counts[row.tripId] ?? (0, 0);
          counts[row.tripId] = (current.$1 + 1, current.$2 + (row.done ? 1 : 0));
        }
        return counts;
      });

  Future<int> createTrip({
    required String festivalId,
    required String title,
    required DateTime startDate,
    required int nights,
    required List<String> checklist,
  }) async {
    final id = await _db
        .into(_db.trips)
        .insert(
          TripsCompanion.insert(
            festivalId: festivalId,
            title: title,
            startDate: startDate,
            nights: Value(nights),
            createdAt: DateTime.now(),
          ),
        );

    await _db.batch((batch) {
      batch.insertAll(_db.checklistItems, [
        for (final (index, label) in checklist.indexed)
          ChecklistItemsCompanion.insert(
            tripId: id,
            label: label,
            position: index,
          ),
      ]);
    });

    return id;
  }

  Future<void> updateNotes(int tripId, String notes) =>
      (_db.update(_db.trips)..where((t) => t.id.equals(tripId)))
          .write(TripsCompanion(notes: Value(notes)));

  Future<void> deleteTrip(int tripId) =>
      (_db.delete(_db.trips)..where((t) => t.id.equals(tripId))).go();

  Future<void> setItemDone(int itemId, bool done) =>
      (_db.update(_db.checklistItems)..where((t) => t.id.equals(itemId)))
          .write(ChecklistItemsCompanion(done: Value(done)));

  Future<void> addItem(int tripId, String label, int position) =>
      _db
          .into(_db.checklistItems)
          .insert(
            ChecklistItemsCompanion.insert(
              tripId: tripId,
              label: label,
              position: position,
            ),
          );

  Future<void> deleteItem(int itemId) =>
      (_db.delete(_db.checklistItems)..where((t) => t.id.equals(itemId))).go();
}
