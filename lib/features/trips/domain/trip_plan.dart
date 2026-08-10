import 'package:flutter/foundation.dart';

import '../../catalog/domain/festival.dart';

/// A planned trip, joined to the festival it is for.
@immutable
class TripPlan {
  const TripPlan({
    required this.id,
    required this.title,
    required this.startDate,
    required this.nights,
    required this.notes,
    required this.festival,
    required this.itemsTotal,
    required this.itemsDone,
  });

  final int id;
  final String title;
  final DateTime startDate;
  final int nights;
  final String notes;

  /// Null when the trip points at a festival this version does not have, which
  /// can happen if a saved trip outlives a content change.
  final Festival? festival;

  final int itemsTotal;
  final int itemsDone;

  DateTime get endDate => startDate.add(Duration(days: nights));

  /// Whole days from today until departure. Negative once it has started.
  int daysUntil(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    return start.difference(today).inDays;
  }

  bool isPast(DateTime now) => now.isAfter(endDate);

  bool isUnderway(DateTime now) =>
      !now.isBefore(startDate) && !now.isAfter(endDate);

  double get packedFraction => itemsTotal == 0 ? 0 : itemsDone / itemsTotal;

  /// The countdown, written the way a person would say it.
  String countdownLabel(DateTime now) {
    if (isUnderway(now)) return 'Happening now';
    final days = daysUntil(now);
    if (days < 0) return 'Finished';
    if (days == 0) return 'Starts today';
    if (days == 1) return 'Tomorrow';
    if (days < 31) return 'In $days days';
    final months = (days / 30).round();
    return months == 1 ? 'In about a month' : 'In about $months months';
  }
}

/// The first checklist for a new trip, drawn from what the festival page
/// already says rather than from a generic packing list.
List<String> defaultChecklist(Festival festival) => [
  'Book a bed — ${festival.crowd.guidance.toLowerCase()}',
  'Confirm the dates: ${_firstSentence(festival.timing)}',
  'Pack for it: ${_firstSentence(festival.dress)}',
  'Budget about \$${festival.budget.dailyLowUsd}–${festival.budget.dailyHighUsd} a day',
  'Learn five phrases in ${festival.language}',
  'Re-read the etiquette rules the night before',
];

String _firstSentence(String text) {
  final end = text.indexOf('. ');
  final sentence = end == -1 ? text : text.substring(0, end);
  return sentence.endsWith('.') ? sentence : '$sentence.';
}
