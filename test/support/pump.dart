import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/app.dart';
import 'package:lanterngame/features/boot/application/boot_controller.dart';
import 'package:lanterngame/features/catalog/application/catalog_providers.dart';

import 'fake_saved_festivals.dart';

/// Boots the real app, router included, and settles the first frame.
///
/// [booted] short-circuits the launch screen for tests that are about
/// something else; boot's own tests pass `booted: false` and drive it.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  bool booted = true,
  bool loadCatalog = true,
}) async {
  final container = ProviderContainer(
    overrides: [
      if (booted) bootHandoffProvider.overrideWith((ref) => true),
      savedFestivalsRepositoryProvider.overrideWithValue(FakeSavedFestivals()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);

  // Skipping the launch screen also skips the step that fills the catalogue,
  // so tests that render content have to load it themselves.
  if (loadCatalog) await container.read(catalogProvider.notifier).load();

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const JokerLanternApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
