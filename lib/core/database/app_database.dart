import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Everything the user creates: what they saved, what they have studied, and
/// the trips they are planning.
///
/// Bundled festival content deliberately lives outside this file. The database
/// holds only what would be lost if it were deleted.
@DriftDatabase(
  tables: [SavedFestivals, StudyCards, ReviewLog, Trips, ChecklistItems],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'lantern'));

  @override
  int get schemaVersion => 1;

  /// Forces the lazy connection to open now.
  ///
  /// Drift connects on first use, which would otherwise put the cost of
  /// creating the file and running migrations on whichever screen happens to
  /// query first. Start-up is the honest place for it.
  Future<void> warmUp() => customSelect('SELECT 1').getSingle();

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // Off by default in SQLite, and the checklist depends on it to clean up
      // after a deleted trip.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
