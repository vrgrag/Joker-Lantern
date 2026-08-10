import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// The festivals a user has kept, as a live view onto the database.
class SavedFestivalsRepository {
  const SavedFestivalsRepository(this._db);

  final AppDatabase _db;

  /// Emits on every change, so a card marked saved on one screen updates on
  /// every other screen showing it without any manual refresh.
  Stream<Set<String>> watchIds() => _db
      .select(_db.savedFestivals)
      .watch()
      .map((rows) => rows.map((row) => row.festivalId).toSet());

  Stream<List<String>> watchOrdered() =>
      (_db.select(_db.savedFestivals)
            ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]))
          .watch()
          .map((rows) => rows.map((row) => row.festivalId).toList());

  Future<void> save(String festivalId) => _db
      .into(_db.savedFestivals)
      .insertOnConflictUpdate(
        SavedFestivalsCompanion.insert(
          festivalId: festivalId,
          savedAt: DateTime.now(),
        ),
      );

  Future<void> remove(String festivalId) =>
      (_db.delete(_db.savedFestivals)
            ..where((t) => t.festivalId.equals(festivalId)))
          .go();

  Future<bool> toggle(String festivalId, {required bool currentlySaved}) async {
    if (currentlySaved) {
      await remove(festivalId);
      return false;
    }
    await save(festivalId);
    return true;
  }
}
