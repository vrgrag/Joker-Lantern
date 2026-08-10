import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/app_assets.dart';
import '../domain/festival.dart';

/// Reads the bundled catalogue off disk.
///
/// The data ships inside the app rather than being fetched, so the catalogue
/// is complete on a plane, in a tent and on the first launch after install.
class FestivalRepository {
  FestivalRepository({AssetBundle? bundle, List<String>? sources})
    : _assets = bundle ?? rootBundle,
      _sources = sources ?? AppAssets.festivalData;

  final AssetBundle _assets;
  final List<String> _sources;

  /// Loads every bundled file, calling [onProgress] with the fraction of files
  /// finished so a caller can show real movement rather than a guess.
  Future<List<Festival>> loadAll({void Function(double)? onProgress}) async {
    final festivals = <Festival>[];

    for (final (index, source) in _sources.indexed) {
      festivals.addAll(await _loadFile(source));
      onProgress?.call((index + 1) / _sources.length);
    }

    _assertUnique(festivals);
    return festivals;
  }

  Future<List<Festival>> _loadFile(String path) async {
    final raw = await _assets.loadString(path);
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw FormatException('$path must contain a JSON list');
    }

    return [
      for (final (index, entry) in decoded.indexed)
        _parse(entry, path: path, index: index),
    ];
  }

  Festival _parse(dynamic entry, {required String path, required int index}) {
    try {
      return Festival.fromJson(entry as Map<String, dynamic>);
    } on FormatException catch (error) {
      // Without the file and position, a typo in one of hundreds of records is
      // a needle in a haystack.
      throw FormatException('$path entry $index: ${error.message}');
    }
  }

  void _assertUnique(List<Festival> festivals) {
    final seen = <String>{};
    for (final festival in festivals) {
      if (!seen.add(festival.id)) {
        throw FormatException('Duplicate festival id "${festival.id}"');
      }
    }
  }
}
