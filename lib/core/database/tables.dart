import 'package:drift/drift.dart';

/// Festivals the user has kept.
///
/// Only the id is stored: the festival itself ships with the app, so copying
/// its text into the database would create a second source of truth that goes
/// stale on the next update.
class SavedFestivals extends Table {
  TextColumn get festivalId => text()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {festivalId};
}

/// Spaced-repetition state for one study card.
///
/// Cards are derived from festival content at runtime and identified by
/// [cardKey], so the schedule survives a content update that rewords a card
/// without changing what it asks about.
@DataClassName('StudySchedule')
class StudyCards extends Table {
  TextColumn get festivalId => text()();
  TextColumn get cardKey => text()();

  DateTimeColumn get due => dateTime()();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();

  /// SM-2 ease factor. Starts at 2.5 and falls when a card is forgotten.
  RealColumn get ease => real().withDefault(const Constant(2.5))();

  IntColumn get repetitions => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastReviewed => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {festivalId, cardKey};
}

/// One answered card.
///
/// Kept as a log rather than as running totals so that statistics can be
/// recomputed — a streak, an accuracy trend, a per-festival breakdown — without
/// having decided in advance which numbers matter.
class ReviewLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get festivalId => text()();
  TextColumn get cardKey => text()();
  DateTimeColumn get reviewedAt => dateTime()();

  /// The user's own rating, 0 (forgot) to 3 (easy).
  IntColumn get grade => integer()();
}

class Trips extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get festivalId => text()();
  TextColumn get title => text()();

  /// The day the user plans to arrive. Festivals move year to year, so this is
  /// the user's date rather than one derived from the catalogue.
  DateTimeColumn get startDate => dateTime()();
  IntColumn get nights => integer().withDefault(const Constant(3))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
}

class ChecklistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get tripId =>
      integer().references(Trips, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer()();
}
