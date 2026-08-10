import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/features/catalog/data/festival_repository.dart';
import 'package:lanterngame/features/catalog/domain/festival.dart';
import 'package:lanterngame/features/catalog/domain/festival_catalog.dart';

/// Checks the data that actually ships.
///
/// The catalogue is written by hand, so these tests are the proofreader: a
/// missing field, a duplicated id or a month outside 1–12 fails here rather
/// than rendering as a blank card on someone's phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FestivalCatalog catalog;

  setUpAll(() async {
    catalog = FestivalCatalog(await FestivalRepository().loadAll());
  });

  test('every bundled file parses and ids are unique', () {
    expect(catalog.length, greaterThanOrEqualTo(25));
    expect(
      catalog.festivals.map((f) => f.id).toSet().length,
      catalog.length,
      reason: 'ids must be unique across all continent files',
    );
  });

  test('every record is complete enough to render a full screen', () {
    for (final f in catalog.festivals) {
      final where = 'festival "${f.id}"';

      expect(f.months, isNotEmpty, reason: '$where has no months');
      for (final month in f.months) {
        expect(month, inInclusiveRange(1, 12), reason: '$where month');
      }

      expect(f.durationDays, greaterThan(0), reason: '$where duration');
      expect(f.traditions.length, greaterThanOrEqualTo(3), reason: '$where traditions');
      expect(f.etiquette.length, greaterThanOrEqualTo(3), reason: '$where etiquette');
      expect(f.phrases.length, greaterThanOrEqualTo(8), reason: '$where phrases');

      expect(
        f.budget.dailyHighUsd,
        greaterThan(f.budget.dailyLowUsd),
        reason: '$where budget band is inverted',
      );

      // Short fields are one line of UI; long ones fill a section. Both have
      // layouts that break if the text is a stub.
      expect(f.tagline.length, greaterThan(20), reason: '$where tagline');
      expect(f.summary.length, greaterThan(120), reason: '$where summary');
      expect(f.history.length, greaterThan(200), reason: '$where history');
      expect(f.dress.length, greaterThan(80), reason: '$where dress');
      expect(f.bestTime.length, greaterThan(80), reason: '$where bestTime');
      expect(f.timing.length, greaterThan(40), reason: '$where timing');
    }
  });

  test('phrases carry a pronunciation and a meaning', () {
    for (final f in catalog.festivals) {
      for (final phrase in f.phrases) {
        expect(phrase.text.trim(), isNotEmpty, reason: f.id);
        expect(phrase.pronunciation.trim(), isNotEmpty, reason: f.id);
        expect(phrase.meaning.trim(), isNotEmpty, reason: f.id);
      }
    }
  });

  test('the filters on offer all lead somewhere', () {
    // An empty result behind a filter chip looks like a bug to the user, so
    // every value the UI can offer must match at least one festival.
    for (final continent in catalog.continents) {
      expect(
        catalog.search(CatalogQuery(continent: continent)),
        isNotEmpty,
        reason: continent.label,
      );
    }
    for (final kind in catalog.kinds) {
      expect(catalog.search(CatalogQuery(kind: kind)), isNotEmpty, reason: kind.label);
    }
  });

  test('every month of the year has something happening', () {
    for (var month = 1; month <= 12; month++) {
      expect(
        catalog.inMonth(month),
        isNotEmpty,
        reason: 'no festival is listed for month $month',
      );
    }
  });

  test('all five continents are represented', () {
    expect(catalog.continents.toSet(), Continent.values.toSet());
  });
}
