import 'package:flutter/foundation.dart';

import '../../catalog/domain/festival.dart';
import '../../catalog/presentation/widgets/month_strip.dart';

enum StudyCardKind {
  timing('When it happens'),
  place('Where it is'),
  dress('What to wear'),
  etiquette('Etiquette'),
  tradition('What you will see'),
  phrase('Language');

  const StudyCardKind(this.label);
  final String label;
}

/// One thing worth remembering about a festival.
///
/// Cards are generated from the bundled text rather than stored, so correcting
/// a fact in the catalogue corrects every card made from it. Only the review
/// schedule is persisted, keyed by [cardKey].
@immutable
class StudyCard {
  const StudyCard({
    required this.festivalId,
    required this.festivalName,
    required this.cardKey,
    required this.kind,
    required this.prompt,
    required this.answer,
    this.hint,
  });

  final String festivalId;
  final String festivalName;

  /// Stable across content edits, so rewording a card keeps its schedule.
  final String cardKey;

  final StudyCardKind kind;
  final String prompt;
  final String answer;

  /// Shown with the answer — the pronunciation of a phrase, for instance.
  final String? hint;

  String get id => '$festivalId/$cardKey';
}

/// Builds the deck for one festival.
///
/// The cards ask the things a traveller would actually be caught out by: the
/// date, the dress, the rule that causes offence, and how to say the eight
/// phrases that matter.
List<StudyCard> cardsForFestival(Festival f) {
  StudyCard card(
    String key,
    StudyCardKind kind,
    String prompt,
    String answer, {
    String? hint,
  }) => StudyCard(
    festivalId: f.id,
    festivalName: f.name,
    cardKey: key,
    kind: kind,
    prompt: prompt,
    answer: answer,
    hint: hint,
  );

  final warnings = f.etiquette.where((e) => e.warning).toList();

  return [
    card(
      'fact:when',
      StudyCardKind.timing,
      'When does ${f.name} take place?',
      '${monthsLabel(f.months)}. ${f.timing}',
    ),
    card(
      'fact:where',
      StudyCardKind.place,
      'Where is ${f.name} held?',
      f.place,
    ),
    card(
      'fact:dress',
      StudyCardKind.dress,
      'What should you wear to ${f.name}?',
      f.dress,
    ),
    card(
      'fact:traditions',
      StudyCardKind.tradition,
      'What will you see at ${f.name}?',
      f.traditions.join('\n\n'),
    ),
    if (warnings.isNotEmpty)
      card(
        'fact:etiquette',
        StudyCardKind.etiquette,
        'What must you not get wrong at ${f.name}?',
        warnings.map((e) => e.advice).join('\n\n'),
      ),
    for (final (index, phrase) in f.phrases.indexed)
      card(
        'phrase:$index',
        StudyCardKind.phrase,
        'How do you say "${phrase.meaning}" in ${f.language}?',
        phrase.text,
        hint: phrase.pronunciation,
      ),
  ];
}
