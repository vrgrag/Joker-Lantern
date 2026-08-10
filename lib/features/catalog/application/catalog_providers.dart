import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../data/festival_repository.dart';
import '../data/saved_festivals_repository.dart';
import '../domain/festival.dart';
import '../domain/festival_catalog.dart';

final festivalRepositoryProvider = Provider<FestivalRepository>(
  (ref) => FestivalRepository(),
);

/// The loaded catalogue.
///
/// Empty until start-up fills it, and synchronous from then on, so screens can
/// read it without an async boundary or a loading state of their own.
final catalogProvider = NotifierProvider<CatalogNotifier, FestivalCatalog>(
  CatalogNotifier.new,
);

class CatalogNotifier extends Notifier<FestivalCatalog> {
  @override
  FestivalCatalog build() => FestivalCatalog.empty;

  Future<void> load({void Function(double)? onProgress}) async {
    final festivals = await ref
        .read(festivalRepositoryProvider)
        .loadAll(onProgress: onProgress);
    state = FestivalCatalog(festivals);
  }
}

final catalogQueryProvider = NotifierProvider<CatalogQueryNotifier, CatalogQuery>(
  CatalogQueryNotifier.new,
);

class CatalogQueryNotifier extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  void setText(String text) => state = state.copyWith(text: text);

  /// Tapping the active value again clears it, so a filter chip is its own
  /// off switch and there is no separate clear control per row.
  void toggleContinent(Continent value) => state = state.continent == value
      ? state.copyWith(clearContinent: true)
      : state.copyWith(continent: value);

  void toggleKind(FestivalKind value) => state = state.kind == value
      ? state.copyWith(clearKind: true)
      : state.copyWith(kind: value);

  void toggleMonth(int value) => state = state.month == value
      ? state.copyWith(clearMonth: true)
      : state.copyWith(month: value);

  void clearFilters() => state = CatalogQuery(text: state.text);

  void clearAll() => state = const CatalogQuery();
}

final searchResultsProvider = Provider<List<Festival>>(
  (ref) => ref.watch(catalogProvider).search(ref.watch(catalogQueryProvider)),
);

/// What is happening this calendar month, for the catalogue's opening shelf.
final thisMonthProvider = Provider<List<Festival>>(
  (ref) => ref.watch(catalogProvider).inMonth(DateTime.now().month),
);

final festivalByIdProvider = Provider.family<Festival?, String>(
  (ref, id) => ref.watch(catalogProvider).byId(id),
);

final savedFestivalsRepositoryProvider = Provider<SavedFestivalsRepository>(
  (ref) => SavedFestivalsRepository(ref.watch(appDatabaseProvider)),
);

/// Ids the user has saved. Empty rather than absent while the first query is
/// in flight, so a card never renders a spinner where a bookmark belongs.
final savedIdsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(savedFestivalsRepositoryProvider).watchIds(),
);

/// Saved festivals, most recently saved first, resolved against the catalogue.
final savedFestivalsProvider = Provider<List<Festival>>((ref) {
  final ids = ref.watch(savedIdsProvider).valueOrNull ?? const <String>{};
  final catalog = ref.watch(catalogProvider);
  return [
    for (final festival in catalog.festivals)
      if (ids.contains(festival.id)) festival,
  ];
});

final saveControllerProvider = Provider<SaveController>(
  (ref) => SaveController(ref),
);

class SaveController {
  const SaveController(this._ref);

  final Ref _ref;

  Future<bool> toggle(String festivalId) {
    final saved =
        _ref.read(savedIdsProvider).valueOrNull?.contains(festivalId) ?? false;
    return _ref
        .read(savedFestivalsRepositoryProvider)
        .toggle(festivalId, currentlySaved: saved);
  }
}
