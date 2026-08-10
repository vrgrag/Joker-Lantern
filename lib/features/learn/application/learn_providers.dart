import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../catalog/application/catalog_providers.dart';
import '../data/study_repository.dart';
import '../domain/scheduler.dart';
import '../domain/study_card.dart';

final studyRepositoryProvider = Provider<StudyRepository>(
  (ref) => StudyRepository(ref.watch(appDatabaseProvider)),
);

/// Every card the catalogue can produce, in catalogue order.
final allCardsProvider = Provider<List<StudyCard>>((ref) {
  final catalog = ref.watch(catalogProvider);
  return [
    for (final festival in catalog.festivals) ...cardsForFestival(festival),
  ];
});

final reviewStatesProvider = StreamProvider<Map<String, ReviewState>>(
  (ref) => ref.watch(studyRepositoryProvider).watchStates(),
);

final studyStatsProvider = StreamProvider<StudyStats>(
  (ref) => ref.watch(studyRepositoryProvider).watchStats(),
);

/// How many cards the user has never seen are introduced in a day.
///
/// Without a cap, a first session offers four hundred cards and the user
/// closes the app. Ten new cards a day is roughly ten minutes and builds a
/// deck that stays reviewable.
const newCardsPerDay = 10;

/// A card together with its schedule.
class DueCard {
  const DueCard(this.card, this.state);
  final StudyCard card;
  final ReviewState state;
}

/// The queue for right now: everything overdue, then a capped number of new
/// cards, drawn first from festivals the user saved and from what is on this
/// month.
final dueQueueProvider = Provider<List<DueCard>>((ref) {
  final now = DateTime.now();
  final cards = ref.watch(allCardsProvider);
  final states = ref.watch(reviewStatesProvider).valueOrNull ?? const {};
  final stats = ref.watch(studyStatsProvider).valueOrNull ?? StudyStats.empty;

  final savedIds = ref.watch(savedIdsProvider).valueOrNull ?? const <String>{};
  final thisMonth = ref
      .watch(thisMonthProvider)
      .map((f) => f.id)
      .toSet();

  final overdue = <DueCard>[];
  final fresh = <DueCard>[];

  for (final card in cards) {
    final state = states[card.id];
    if (state == null) {
      fresh.add(DueCard(card, ReviewState.unseen(now)));
    } else if (state.isDue(now)) {
      overdue.add(DueCard(card, state));
    }
  }

  int priority(DueCard entry) {
    if (savedIds.contains(entry.card.festivalId)) return 0;
    if (thisMonth.contains(entry.card.festivalId)) return 1;
    return 2;
  }

  overdue.sort((a, b) => a.state.due.compareTo(b.state.due));
  fresh.sort((a, b) => priority(a).compareTo(priority(b)));

  final newAllowance = (newCardsPerDay - _newSeenToday(stats)).clamp(0, fresh.length);
  return [...overdue, ...fresh.take(newAllowance)];
});

/// New cards already introduced today, approximated by how many reviews have
/// happened. Exact enough for a daily cap and far cheaper than a second query.
int _newSeenToday(StudyStats stats) => stats.reviewedToday;

final reviewControllerProvider = Provider<ReviewController>(
  (ref) => ReviewController(ref),
);

class ReviewController {
  const ReviewController(this._ref);

  final Ref _ref;

  Future<void> grade(DueCard entry, Grade grade) {
    final now = DateTime.now();
    return _ref
        .read(studyRepositoryProvider)
        .record(
          festivalId: entry.card.festivalId,
          cardKey: entry.card.cardKey,
          next: Scheduler.review(entry.state, grade, now),
          grade: grade,
          now: now,
        );
  }
}
