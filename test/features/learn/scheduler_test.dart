import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/features/learn/domain/scheduler.dart';

void main() {
  final now = DateTime(2026, 8, 7, 20);

  group('a card you keep recalling', () {
    test('comes back tomorrow, then in a week, then further out each time', () {
      var state = ReviewState.unseen(now);
      final intervals = <int>[];

      for (var i = 0; i < 5; i++) {
        state = Scheduler.review(state, Grade.good, now);
        intervals.add(state.intervalDays);
      }

      expect(intervals.take(2), [1, 6]);
      // Each later interval is the previous one stretched by the ease, so the
      // gaps have to keep growing.
      expect(_isStrictlyIncreasing(intervals), isTrue, reason: '$intervals');
    });

    test('is never scheduled beyond two years out', () {
      var state = ReviewState.unseen(now);
      for (var i = 0; i < 40; i++) {
        state = Scheduler.review(state, Grade.easy, now);
      }
      expect(state.intervalDays, lessThanOrEqualTo(730));
    });
  });

  group('a card you forget', () {
    test('returns within the same session rather than tomorrow', () {
      final state = Scheduler.review(
        ReviewState.unseen(now),
        Grade.forgot,
        now,
      );

      expect(state.intervalDays, 0);
      expect(state.due.difference(now).inMinutes, 10);
      expect(state.lapses, 1);
    });

    test('loses its streak but keeps most of its ease', () {
      var state = ReviewState.unseen(now);
      for (var i = 0; i < 4; i++) {
        state = Scheduler.review(state, Grade.good, now);
      }
      final before = state.ease;

      state = Scheduler.review(state, Grade.forgot, now);

      expect(state.repetitions, 0, reason: 'the streak restarts');
      expect(state.ease, closeTo(before - 0.2, 0.0001));
      expect(state.ease, greaterThanOrEqualTo(Scheduler.minimumEase));
    });

    test('cannot be driven below the minimum ease however often it is missed', () {
      var state = ReviewState.unseen(now);
      for (var i = 0; i < 30; i++) {
        state = Scheduler.review(state, Grade.forgot, now);
      }
      expect(state.ease, Scheduler.minimumEase);
    });
  });

  group('the button previews', () {
    test('say what the user is actually choosing', () {
      final unseen = ReviewState.unseen(now);

      expect(Scheduler.previewLabel(unseen, Grade.forgot, now), '10 min');
      expect(Scheduler.previewLabel(unseen, Grade.good, now), '1 day');
    });

    test('switch to months once the gap is long', () {
      final mature = ReviewState(
        due: now,
        intervalDays: 40,
        repetitions: 5,
      );

      expect(
        Scheduler.previewLabel(mature, Grade.good, now),
        contains('month'),
      );
    });
  });

  test('an unseen card is due immediately', () {
    final state = ReviewState.unseen(now);
    expect(state.isNew, isTrue);
    expect(state.isDue(now), isTrue);
  });
}

bool _isStrictlyIncreasing(List<int> values) {
  for (var i = 1; i < values.length; i++) {
    if (values[i] <= values[i - 1]) return false;
  }
  return true;
}
