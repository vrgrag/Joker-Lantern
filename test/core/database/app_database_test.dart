import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('the schema opens and answers a query', () async {
    await db.warmUp();
    expect(await db.select(db.savedFestivals).get(), isEmpty);
  });

  test('a saved festival survives a round trip and can be replaced', () async {
    final entry = SavedFestivalsCompanion.insert(
      festivalId: 'las-fallas',
      savedAt: DateTime(2026, 3, 15),
    );
    await db.into(db.savedFestivals).insert(entry);

    final saved = await db.select(db.savedFestivals).getSingle();
    expect(saved.festivalId, 'las-fallas');

    // Saving twice is a normal double tap, not an error.
    await db.into(db.savedFestivals).insertOnConflictUpdate(entry);
    expect(await db.select(db.savedFestivals).get(), hasLength(1));
  });

  test('deleting a trip takes its checklist with it', () async {
    final tripId = await db
        .into(db.trips)
        .insert(
          TripsCompanion.insert(
            festivalId: 'diwali',
            title: 'Varanasi, first time',
            startDate: DateTime(2026, 11, 8),
            createdAt: DateTime(2026, 8, 7),
          ),
        );

    await db
        .into(db.checklistItems)
        .insert(
          ChecklistItemsCompanion.insert(
            tripId: tripId,
            label: 'Book the dawn boat',
            position: 0,
          ),
        );
    expect(await db.select(db.checklistItems).get(), hasLength(1));

    await (db.delete(db.trips)..where((t) => t.id.equals(tripId))).go();

    // This only holds because foreign keys are switched on when the database
    // opens; SQLite ignores the constraint otherwise.
    expect(await db.select(db.checklistItems).get(), isEmpty);
  });

  test('study state is keyed per card, not per festival', () async {
    for (final key in ['phrase-1', 'phrase-2']) {
      await db
          .into(db.studyCards)
          .insert(
            StudyCardsCompanion.insert(
              festivalId: 'holi',
              cardKey: key,
              due: DateTime(2026, 8, 8),
            ),
          );
    }

    final cards = await db.select(db.studyCards).get();
    expect(cards, hasLength(2));
    expect(cards.every((c) => c.ease == 2.5 && c.repetitions == 0), isTrue);
  });
}
