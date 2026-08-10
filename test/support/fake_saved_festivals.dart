import 'dart:async';

import 'package:lanterngame/features/catalog/data/saved_festivals_repository.dart';

/// Stands in for the database in widget tests.
///
/// Opening sqlite inside a widget test's fake-async zone leaves drift holding
/// work the zone never runs again, which hangs the rest of the file. The real
/// schema is covered by its own tests against a native connection; here the
/// only thing under test is what the UI does with the answer.
class FakeSavedFestivals implements SavedFestivalsRepository {
  final Set<String> _ids = {};
  final _changes = StreamController<Set<String>>.broadcast();

  Set<String> get ids => Set.unmodifiable(_ids);

  void _emit() => _changes.add({..._ids});

  @override
  Stream<Set<String>> watchIds() async* {
    yield {..._ids};
    yield* _changes.stream;
  }

  @override
  Stream<List<String>> watchOrdered() =>
      watchIds().map((ids) => ids.toList(growable: false));

  @override
  Future<void> save(String festivalId) async {
    _ids.add(festivalId);
    _emit();
  }

  @override
  Future<void> remove(String festivalId) async {
    _ids.remove(festivalId);
    _emit();
  }

  @override
  Future<bool> toggle(
    String festivalId, {
    required bool currentlySaved,
  }) async {
    if (currentlySaved) {
      await remove(festivalId);
      return false;
    }
    await save(festivalId);
    return true;
  }
}
