import 'package:flutter/foundation.dart';

import 'festival.dart';

/// What the user is currently looking for.
@immutable
class CatalogQuery {
  const CatalogQuery({
    this.text = '',
    this.continent,
    this.kind,
    this.month,
  });

  final String text;
  final Continent? continent;
  final FestivalKind? kind;

  /// Calendar month, 1 to 12.
  final int? month;

  bool get isEmpty =>
      text.trim().isEmpty && continent == null && kind == null && month == null;

  /// How many filters are switched on, for a badge on the filter control.
  int get activeFilters => [
    continent,
    kind,
    month,
  ].where((f) => f != null).length;

  CatalogQuery copyWith({
    String? text,
    Continent? continent,
    FestivalKind? kind,
    int? month,
    bool clearContinent = false,
    bool clearKind = false,
    bool clearMonth = false,
  }) => CatalogQuery(
    text: text ?? this.text,
    continent: clearContinent ? null : continent ?? this.continent,
    kind: clearKind ? null : kind ?? this.kind,
    month: clearMonth ? null : month ?? this.month,
  );

  @override
  bool operator ==(Object other) =>
      other is CatalogQuery &&
      other.text == text &&
      other.continent == continent &&
      other.kind == kind &&
      other.month == month;

  @override
  int get hashCode => Object.hash(text, continent, kind, month);
}

/// The bundled festivals, plus the lookups the UI needs.
///
/// Fewer than a hundred records live here, so filtering is a linear pass over
/// a list. A database would add a build step, a schema migration and an async
/// boundary to answer questions that take well under a millisecond in memory.
@immutable
class FestivalCatalog {
  FestivalCatalog(List<Festival> festivals)
    : festivals = List.unmodifiable(festivals),
      _byId = {for (final f in festivals) f.id: f},
      _searchText = {for (final f in festivals) f.id: _foldSearchable(f)};

  static final empty = FestivalCatalog(const []);

  final List<Festival> festivals;
  final Map<String, Festival> _byId;
  final Map<String, String> _searchText;

  bool get isEmpty => festivals.isEmpty;
  int get length => festivals.length;

  Festival? byId(String id) => _byId[id];

  /// Countries present in the catalogue, alphabetically.
  List<String> get countries =>
      (festivals.map((f) => f.country).toSet().toList()..sort());

  /// Kinds that actually have entries, so the filter never offers an empty
  /// result.
  List<FestivalKind> get kinds => FestivalKind.values
      .where((k) => festivals.any((f) => f.kind == k))
      .toList(growable: false);

  List<Continent> get continents => Continent.values
      .where((c) => festivals.any((f) => f.continent == c))
      .toList(growable: false);

  /// Festivals matching [query], ordered by name.
  ///
  /// Text is matched against name, place and tagline with accents folded away,
  /// so "Quebec" finds "Québec" and "Dia de Muertos" finds "Día de Muertos".
  List<Festival> search(CatalogQuery query) {
    final needle = _fold(query.text.trim());

    final results = festivals.where((f) {
      if (query.continent != null && f.continent != query.continent) {
        return false;
      }
      if (query.kind != null && f.kind != query.kind) return false;
      if (query.month != null && !f.months.contains(query.month)) return false;
      if (needle.isEmpty) return true;
      return _searchText[f.id]!.contains(needle);
    }).toList();

    results.sort((a, b) => a.name.compareTo(b.name));
    return List.unmodifiable(results);
  }

  /// Festivals happening in [month], for the "what is on now" shelf.
  List<Festival> inMonth(int month) =>
      festivals.where((f) => f.months.contains(month)).toList(growable: false);

  static String _foldSearchable(Festival f) => _fold(
    [
      f.name,
      f.city,
      f.country,
      f.tagline,
      f.kind.label,
      f.continent.label,
      f.summary,
      ...f.traditions,
      for (final e in f.etiquette) e.advice,
      for (final p in f.phrases) '${p.text} ${p.pronunciation} ${p.meaning}',
    ].join(' '),
  );
}

/// Lowercases and strips the accents an English keyboard cannot easily type.
String _fold(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    buffer.write(_accents[rune] ?? String.fromCharCode(rune));
  }
  return buffer.toString();
}

const _accents = <int, String>{
  0xE0: 'a', 0xE1: 'a', 0xE2: 'a', 0xE3: 'a', 0xE4: 'a', 0xE5: 'a',
  0xE7: 'c',
  0xE8: 'e', 0xE9: 'e', 0xEA: 'e', 0xEB: 'e',
  0xEC: 'i', 0xED: 'i', 0xEE: 'i', 0xEF: 'i',
  0xF1: 'n',
  0xF2: 'o', 0xF3: 'o', 0xF4: 'o', 0xF5: 'o', 0xF6: 'o', 0xF8: 'o',
  0xF9: 'u', 0xFA: 'u', 0xFB: 'u', 0xFC: 'u',
  0xFD: 'y', 0xFF: 'y',
  0x101: 'a', 0x113: 'e', 0x12B: 'i', 0x14D: 'o', 0x16B: 'u',
};
