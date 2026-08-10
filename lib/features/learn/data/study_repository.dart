import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/scheduler.dart';

/// Numbers the profile and the learn screen report, computed from the log
/// rather than kept as running totals.
class StudyStats {
  const StudyStats({
    required this.reviewedToday,
    required this.correctToday,
    required this.cardsStarted,
    required this.cardsKnown,
    required this.streakDays,
  });

  static const empty = StudyStats(
    reviewedToday: 0,
    correctToday: 0,
    cardsStarted: 0,
    cardsKnown: 0,
    streakDays: 0,
  );

  final int reviewedToday;
  final int correctToday;

  /// Cards seen at least once.
  final int cardsStarted;

  /// Cards whose next review is more than three weeks out — the point at which
  /// something has genuinely stuck rather than merely been seen.
  final int cardsKnown;

  final int streakDays;

  double get accuracyToday =>
      reviewedToday == 0 ? 0 : correctToday / reviewedToday;
}

class StudyRepository {
  const StudyRepository(this._db);

  final AppDatabase _db;

  Stream<Map<String, ReviewState>> watchStates() =>
      _db.select(_db.studyCards).watch().map(
        (rows) => {
          for (final row in rows) '${row.festivalId}/${row.cardKey}': ReviewState(
            due: row.due,
            intervalDays: row.intervalDays,
            ease: row.ease,
            repetitions: row.repetitions,
            lapses: row.lapses,
            lastReviewed: row.lastReviewed,
          ),
        },
      );

  Future<void> record({
    required String festivalId,
    required String cardKey,
    required ReviewState next,
    required Grade grade,
    required DateTime now,
  }) async {
    await _db.batch((batch) {
      batch.insert(
        _db.studyCards,
        StudyCardsCompanion.insert(
          festivalId: festivalId,
          cardKey: cardKey,
          due: next.due,
          intervalDays: Value(next.intervalDays),
          ease: Value(next.ease),
          repetitions: Value(next.repetitions),
          lapses: Value(next.lapses),
          lastReviewed: Value(now),
        ),
        onConflict: DoUpdate(
          (_) => StudyCardsCompanion(
            due: Value(next.due),
            intervalDays: Value(next.intervalDays),
            ease: Value(next.ease),
            repetitions: Value(next.repetitions),
            lapses: Value(next.lapses),
            lastReviewed: Value(now),
          ),
        ),
      );
      batch.insert(
        _db.reviewLog,
        ReviewLogCompanion.insert(
          festivalId: festivalId,
          cardKey: cardKey,
          reviewedAt: now,
          grade: grade.value,
        ),
      );
    });
  }

  Stream<StudyStats> watchStats() {
    // Both tables feed the same summary, so the stream has to react to either.
    return _db
        .select(_db.reviewLog)
        .watch()
        .asyncMap((log) async => _summarise(log, await _db.select(_db.studyCards).get()));
  }

  StudyStats _summarise(List<ReviewLogData> log, List<StudySchedule> cards) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final todays = log.where((r) => !r.reviewedAt.isBefore(today));

    return StudyStats(
      reviewedToday: todays.length,
      correctToday: todays.where((r) => r.grade > Grade.forgot.value).length,
      cardsStarted: cards.length,
      cardsKnown: cards.where((c) => c.intervalDays >= 21).length,
      streakDays: _streak(log, today),
    );
  }

  /// Consecutive days ending today (or yesterday, if today is not done yet) on
  /// which at least one card was reviewed.
  int _streak(List<ReviewLogData> log, DateTime today) {
    if (log.isEmpty) return 0;

    final days = log
        .map((r) => DateTime(r.reviewedAt.year, r.reviewedAt.month, r.reviewedAt.day))
        .toSet();

    var cursor = days.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    if (!days.contains(cursor)) return 0;

    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> resetAll() async {
    await _db.delete(_db.studyCards).go();
    await _db.delete(_db.reviewLog).go();
  }
}
