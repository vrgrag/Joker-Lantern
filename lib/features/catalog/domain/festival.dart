import 'package:flutter/foundation.dart';

/// Where a festival takes place, coarse enough to be a useful filter.
enum Continent {
  africa('Africa'),
  americas('Americas'),
  asia('Asia'),
  europe('Europe'),
  oceania('Oceania');

  const Continent(this.label);
  final String label;
}

/// What kind of event it is. These are the shelves of the catalogue, so the
/// set is deliberately small — a festival belongs to exactly one.
enum FestivalKind {
  carnival('Carnival', 'Masks, parades and street processions'),
  lights('Festival of light', 'Lanterns, lamps and illumination'),
  fire('Fire festival', 'Bonfires, torches and effigies'),
  water('Water festival', 'Rivers, boats and ritual bathing'),
  harvest('Harvest festival', 'Crops, food and the turning season'),
  music('Music festival', 'Traditional performance and dance'),
  remembrance('Remembrance', 'Honouring ancestors and the dead'),
  spring('Spring festival', 'Welcoming the end of winter');

  const FestivalKind(this.label, this.description);
  final String label;
  final String description;
}

/// How busy it gets, which changes how far ahead you have to plan.
enum Crowd {
  intimate('Intimate', 'Thousands. You can arrive on the day.'),
  busy('Busy', 'Tens of thousands. Book a month or two ahead.'),
  immense('Immense', 'Hundreds of thousands or more. Book months ahead.');

  const Crowd(this.label, this.guidance);
  final String label;
  final String guidance;
}

/// A single piece of etiquette. [warning] marks the ones where getting it
/// wrong causes offence rather than mild embarrassment.
@immutable
class Etiquette {
  const Etiquette({required this.advice, required this.warning});

  final String advice;
  final bool warning;

  factory Etiquette.fromJson(Map<String, dynamic> json) => Etiquette(
    advice: json.str('advice'),
    warning: json['warning'] as bool? ?? false,
  );
}

/// Rough daily cost on the ground, excluding flights.
///
/// Given as a band in US dollars because it is the one unit every reader can
/// convert from, with a note for the costs that are specific to the event.
@immutable
class Budget {
  const Budget({
    required this.dailyLowUsd,
    required this.dailyHighUsd,
    required this.note,
  });

  final int dailyLowUsd;
  final int dailyHighUsd;
  final String note;

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
    dailyLowUsd: json.int_('dailyLowUsd'),
    dailyHighUsd: json.int_('dailyHighUsd'),
    note: json.str('note'),
  );
}

/// A phrase worth knowing, with the sound written out for someone who does not
/// read the script.
@immutable
class Phrase {
  const Phrase({
    required this.text,
    required this.pronunciation,
    required this.meaning,
  });

  final String text;
  final String pronunciation;
  final String meaning;

  factory Phrase.fromJson(Map<String, dynamic> json) => Phrase(
    text: json.str('text'),
    pronunciation: json.str('pronunciation'),
    meaning: json.str('meaning'),
  );
}

@immutable
class Festival {
  const Festival({
    required this.id,
    required this.name,
    required this.city,
    required this.country,
    required this.continent,
    required this.kind,
    required this.months,
    required this.timing,
    required this.durationDays,
    required this.crowd,
    required this.tagline,
    required this.summary,
    required this.history,
    required this.traditions,
    required this.dress,
    required this.etiquette,
    required this.budget,
    required this.bestTime,
    required this.language,
    required this.phrases,
  });

  final String id;
  final String name;
  final String city;
  final String country;
  final Continent continent;
  final FestivalKind kind;

  /// Calendar months the festival can fall in. Several entries are lunar or
  /// tied to Easter, so more than one month is normal rather than an error.
  final List<int> months;

  /// How the date is actually determined, in plain words.
  final String timing;

  final int durationDays;
  final Crowd crowd;

  /// One line for the catalogue list.
  final String tagline;

  final String summary;
  final String history;
  final List<String> traditions;
  final String dress;
  final List<Etiquette> etiquette;
  final Budget budget;

  /// Which day, and which hours, are worth being there for.
  final String bestTime;

  /// The language the phrases are in.
  final String language;
  final List<Phrase> phrases;

  String get place => '$city, $country';

  factory Festival.fromJson(Map<String, dynamic> json) => Festival(
    id: json.str('id'),
    name: json.str('name'),
    city: json.str('city'),
    country: json.str('country'),
    continent: _byName(Continent.values, json.str('continent'), 'continent'),
    kind: _byName(FestivalKind.values, json.str('kind'), 'kind'),
    months: json.list('months').map((m) => m as int).toList(growable: false),
    timing: json.str('timing'),
    durationDays: json.int_('durationDays'),
    crowd: _byName(Crowd.values, json.str('crowd'), 'crowd'),
    tagline: json.str('tagline'),
    summary: json.str('summary'),
    history: json.str('history'),
    traditions: json.strings('traditions'),
    dress: json.str('dress'),
    etiquette: json
        .list('etiquette')
        .map((e) => Etiquette.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    budget: Budget.fromJson(json['budget'] as Map<String, dynamic>),
    bestTime: json.str('bestTime'),
    language: json.str('language'),
    phrases: json
        .list('phrases')
        .map((p) => Phrase.fromJson(p as Map<String, dynamic>))
        .toList(growable: false),
  );
}

T _byName<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown $field "$name"');
}

/// Parsing helpers that fail with the offending field named.
///
/// A bundled data file is authored by hand, so a typo is the likely failure
/// and "type 'Null' is not a subtype of String" is not a useful thing to read
/// when it happens.
extension on Map<String, dynamic> {
  String str(String key) {
    final value = this[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Field "$key" must be a non-empty string');
  }

  int int_(String key) {
    final value = this[key];
    if (value is int) return value;
    throw FormatException('Field "$key" must be an integer');
  }

  List<dynamic> list(String key) {
    final value = this[key];
    if (value is List && value.isNotEmpty) return value;
    throw FormatException('Field "$key" must be a non-empty list');
  }

  List<String> strings(String key) =>
      list(key).map((e) => e as String).toList(growable: false);
}
