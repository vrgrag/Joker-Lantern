import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/features/catalog/domain/festival.dart';
import 'package:lanterngame/features/catalog/domain/festival_catalog.dart';

Festival festival({
  required String id,
  String name = 'Test Festival',
  String city = 'Somewhere',
  String country = 'Nowhere',
  Continent continent = Continent.europe,
  FestivalKind kind = FestivalKind.lights,
  List<int> months = const [6],
  String tagline = 'A line about the festival',
}) => Festival(
  id: id,
  name: name,
  city: city,
  country: country,
  continent: continent,
  kind: kind,
  months: months,
  timing: 'Some time',
  durationDays: 1,
  crowd: Crowd.busy,
  tagline: tagline,
  summary: 'Summary',
  history: 'History',
  traditions: const ['One'],
  dress: 'Dress',
  etiquette: const [Etiquette(advice: 'Be kind', warning: false)],
  budget: const Budget(dailyLowUsd: 10, dailyHighUsd: 20, note: 'Note'),
  bestTime: 'Morning',
  language: 'English',
  phrases: const [
    Phrase(text: 'Hello', pronunciation: 'heh-LO', meaning: 'Hello'),
  ],
);

void main() {
  final catalog = FestivalCatalog([
    festival(
      id: 'quebec',
      name: 'Carnaval de Québec',
      city: 'Québec City',
      country: 'Canada',
      continent: Continent.americas,
      kind: FestivalKind.carnival,
      months: [1, 2],
    ),
    festival(
      id: 'muertos',
      name: 'Día de Muertos',
      city: 'Oaxaca',
      country: 'Mexico',
      continent: Continent.americas,
      kind: FestivalKind.remembrance,
      months: [10, 11],
    ),
    festival(
      id: 'lumieres',
      name: 'Fête des Lumières',
      city: 'Lyon',
      country: 'France',
      continent: Continent.europe,
      kind: FestivalKind.lights,
      months: [12],
    ),
  ]);

  List<String> ids(List<Festival> results) =>
      results.map((f) => f.id).toList(growable: false);

  test('an empty query returns everything, ordered by name', () {
    expect(ids(catalog.search(const CatalogQuery())), [
      'quebec',
      'muertos',
      'lumieres',
    ]);
  });

  test('search ignores accents the reader cannot easily type', () {
    // Someone typing on an English keyboard writes "Quebec", not "Québec".
    expect(ids(catalog.search(const CatalogQuery(text: 'quebec'))), ['quebec']);
    expect(ids(catalog.search(const CatalogQuery(text: 'dia de'))), ['muertos']);
    expect(ids(catalog.search(const CatalogQuery(text: 'lumieres'))), [
      'lumieres',
    ]);
  });

  test('search covers place and kind, not just the name', () {
    expect(ids(catalog.search(const CatalogQuery(text: 'mexico'))), ['muertos']);
    expect(ids(catalog.search(const CatalogQuery(text: 'lyon'))), ['lumieres']);
    expect(
      ids(catalog.search(const CatalogQuery(text: 'carnival'))),
      ['quebec'],
    );
  });

  test('filters combine rather than replace each other', () {
    final americanCarnival = catalog.search(
      const CatalogQuery(
        continent: Continent.americas,
        kind: FestivalKind.carnival,
      ),
    );
    expect(ids(americanCarnival), ['quebec']);

    final impossible = catalog.search(
      const CatalogQuery(
        continent: Continent.europe,
        kind: FestivalKind.carnival,
      ),
    );
    expect(impossible, isEmpty);
  });

  test('a month filter matches any of a festival\'s months', () {
    expect(ids(catalog.search(const CatalogQuery(month: 2))), ['quebec']);
    expect(ids(catalog.search(const CatalogQuery(month: 11))), ['muertos']);
    expect(catalog.search(const CatalogQuery(month: 7)), isEmpty);
  });

  test('text and filters apply together', () {
    expect(
      catalog.search(
        const CatalogQuery(text: 'quebec', continent: Continent.europe),
      ),
      isEmpty,
    );
  });

  test('a query reports how many filters are on, ignoring free text', () {
    const query = CatalogQuery(text: 'anything', continent: Continent.europe);
    expect(query.activeFilters, 1);
    expect(query.isEmpty, isFalse);
    expect(const CatalogQuery().isEmpty, isTrue);
  });

  test('clearing filters keeps what was typed', () {
    const query = CatalogQuery(
      text: 'lyon',
      continent: Continent.europe,
      month: 12,
    );
    final cleared = CatalogQuery(text: query.text);
    expect(cleared.text, 'lyon');
    expect(cleared.activeFilters, 0);
  });

  test('only continents and kinds that have entries are offered', () {
    expect(catalog.continents, [Continent.americas, Continent.europe]);
    expect(catalog.kinds, contains(FestivalKind.carnival));
    expect(catalog.kinds, isNot(contains(FestivalKind.water)));
  });

  test('lookup by id finds a festival and tolerates a miss', () {
    expect(catalog.byId('lumieres')?.city, 'Lyon');
    expect(catalog.byId('nonexistent'), isNull);
  });
}
