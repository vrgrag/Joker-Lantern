import 'package:flutter/foundation.dart';

/// How well the card was recalled. Four buttons is the most a person will
/// reliably distinguish between while reviewing quickly.
enum Grade {
  forgot(0, 'Forgot'),
  hard(1, 'Hard'),
  good(2, 'Good'),
  easy(3, 'Easy');

  const Grade(this.value, this.label);
  final int value;
  final String label;

  static Grade fromValue(int value) =>
      values.firstWhere((g) => g.value == value, orElse: () => Grade.good);
}

/// The schedule for one card.
@immutable
class ReviewState {
  const ReviewState({
    required this.due,
    this.intervalDays = 0,
    this.ease = 2.5,
    this.repetitions = 0,
    this.lapses = 0,
    this.lastReviewed,
  });

  /// A card the user has never seen. Due immediately, by definition.
  const ReviewState.unseen(DateTime now)
    : due = now,
      intervalDays = 0,
      ease = 2.5,
      repetitions = 0,
      lapses = 0,
      lastReviewed = null;

  final DateTime due;
  final int intervalDays;
  final double ease;
  final int repetitions;
  final int lapses;
  final DateTime? lastReviewed;

  bool get isNew => repetitions == 0 && lastReviewed == null;
  bool isDue(DateTime now) => !due.isAfter(now);
}

/// SM-2, the spaced repetition algorithm behind most flashcard software.
///
/// The idea is that the right moment to see a card again is just before you
/// would have forgotten it, and that moment gets later every time you recall
/// it successfully. Forgetting resets the interval but only dents the ease, so
/// one bad day does not undo weeks of work.
abstract final class Scheduler {
  static const minimumEase = 1.3;
  static const maximumEase = 3.0;

  /// Intervals for the first two successful recalls, in days. After that the
  /// interval is multiplied by the card's ease.
  static const _firstInterval = 1;
  static const _secondInterval = 6;

  static ReviewState review(ReviewState state, Grade grade, DateTime now) {
    if (grade == Grade.forgot) {
      return ReviewState(
        // Ten minutes, not tomorrow: a card you just failed should come back
        // in the same session while the correction is fresh.
        due: now.add(const Duration(minutes: 10)),
        intervalDays: 0,
        ease: _clampEase(state.ease - 0.2),
        repetitions: 0,
        lapses: state.lapses + 1,
        lastReviewed: now,
      );
    }

    final repetitions = state.repetitions + 1;
    final ease = _clampEase(state.ease + _easeDelta(grade));

    final interval = switch (repetitions) {
      1 => _firstInterval,
      2 => _secondInterval,
      _ => (state.intervalDays * ease).round().clamp(1, 365 * 2),
    };

    return ReviewState(
      due: DateTime(now.year, now.month, now.day + interval, now.hour, now.minute),
      intervalDays: interval,
      ease: ease,
      repetitions: repetitions,
      lapses: state.lapses,
      lastReviewed: now,
    );
  }

  static double _easeDelta(Grade grade) => switch (grade) {
    Grade.forgot => -0.2,
    Grade.hard => -0.15,
    Grade.good => 0,
    Grade.easy => 0.15,
  };

  static double _clampEase(double ease) =>
      ease.clamp(minimumEase, maximumEase).toDouble();

  /// Plain-language preview for the button, so the user can see what choosing
  /// it costs them.
  static String previewLabel(ReviewState state, Grade grade, DateTime now) {
    final next = review(state, grade, now);
    if (next.intervalDays == 0) return '10 min';
    if (next.intervalDays == 1) return '1 day';
    if (next.intervalDays < 30) return '${next.intervalDays} days';
    final months = (next.intervalDays / 30).round();
    return months == 1 ? '1 month' : '$months months';
  }
}
