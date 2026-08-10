import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';

/// Writes everything the app knows about the user to a single readable file.
///
/// The point is that leaving is easy: one tap produces a JSON file with the
/// saved festivals, the trips, and the review history, in plain field names
/// anyone can read.
class DataExporter {
  const DataExporter(this._db);

  final AppDatabase _db;

  static const formatVersion = 1;

  Future<String> buildJson() async {
    final saved = await _db.select(_db.savedFestivals).get();
    final trips = await _db.select(_db.trips).get();
    final items = await _db.select(_db.checklistItems).get();
    final schedules = await _db.select(_db.studyCards).get();
    final log = await _db.select(_db.reviewLog).get();

    String iso(DateTime value) => value.toIso8601String();

    final payload = {
      'format': formatVersion,
      'app': 'Joker Lantern',
      'exportedAt': iso(DateTime.now()),
      'savedFestivals': [
        for (final row in saved)
          {'festivalId': row.festivalId, 'savedAt': iso(row.savedAt)},
      ],
      'trips': [
        for (final trip in trips)
          {
            'title': trip.title,
            'festivalId': trip.festivalId,
            'startDate': iso(trip.startDate),
            'nights': trip.nights,
            'notes': trip.notes,
            'checklist': [
              for (final item in items.where((i) => i.tripId == trip.id))
                {'label': item.label, 'done': item.done},
            ],
          },
      ],
      'studySchedule': [
        for (final row in schedules)
          {
            'festivalId': row.festivalId,
            'cardKey': row.cardKey,
            'due': iso(row.due),
            'intervalDays': row.intervalDays,
            'ease': row.ease,
            'repetitions': row.repetitions,
            'lapses': row.lapses,
          },
      ],
      'reviewLog': [
        for (final row in log)
          {
            'festivalId': row.festivalId,
            'cardKey': row.cardKey,
            'reviewedAt': iso(row.reviewedAt),
            'grade': row.grade,
          },
      ],
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Writes the export to a temporary file and returns it, ready to be handed
  /// to the share sheet. Temporary is deliberate: the file is a copy, and the
  /// system clears it once the user has put it where they want it.
  Future<File> writeToTemporaryFile() async {
    final directory = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final file = File(p.join(directory.path, 'joker-lantern-$stamp.json'));
    return file.writeAsString(await buildJson(), flush: true);
  }

  /// Removes every row the user created. Bundled festival content is untouched
  /// because it was never theirs to delete.
  Future<void> eraseEverything() async {
    await _db.batch((batch) {
      batch.deleteAll(_db.reviewLog);
      batch.deleteAll(_db.studyCards);
      batch.deleteAll(_db.checklistItems);
      batch.deleteAll(_db.trips);
      batch.deleteAll(_db.savedFestivals);
    });
  }
}

final dataExporterProvider = Provider<DataExporter>(
  (ref) => DataExporter(ref.watch(appDatabaseProvider)),
);
