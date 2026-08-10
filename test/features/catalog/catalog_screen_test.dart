import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/router.dart';
import 'package:lanterngame/features/catalog/application/catalog_providers.dart';
import 'package:lanterngame/features/catalog/domain/festival.dart';
import 'package:lanterngame/features/catalog/presentation/festival_screen.dart';
import 'package:lanterngame/features/catalog/presentation/widgets/festival_card.dart';

import '../../support/pump.dart';

/// A phone-shaped viewport. The default 800x600 test surface is wider and
/// shorter than any phone, which changes what falls below the fold.
void usePhoneViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  addTearDown(tester.view.reset);
}

Future<void> searchFor(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  testWidgets('the catalogue lists festivals and opens one', (tester) async {
    usePhoneViewport(tester);
    await pumpApp(tester);

    expect(find.byType(FestivalCard), findsWidgets);

    await searchFor(tester, 'fallas');
    await tester.tap(find.text('Las Fallas'));
    await tester.pumpAndSettle();

    expect(find.byType(FestivalScreen), findsOneWidget);
    expect(find.text('Valencia, Spain'), findsOneWidget);
    expect(find.text('FIRE FESTIVAL'), findsOneWidget);
  });


  testWidgets('searching narrows the list to what was typed', (tester) async {
    usePhoneViewport(tester);
    await pumpApp(tester);

    await searchFor(tester, 'venice');

    expect(find.text('Carnevale di Venezia'), findsOneWidget);
    expect(find.text('Las Fallas'), findsNothing);
  });

  testWidgets('an impossible combination explains itself and offers a way out', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final container = await pumpApp(tester);

    await searchFor(tester, 'venice');

    // Venice is in Europe, so filtering to Africa can only come up empty.
    container
        .read(catalogQueryProvider.notifier)
        .toggleContinent(Continent.africa);
    await tester.pump();

    expect(find.text('No festival fits that'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pump();

    expect(find.text('Carnevale di Venezia'), findsOneWidget);
    expect(container.read(catalogQueryProvider).text, 'venice');
  });

  testWidgets('saving a festival is remembered and shown on its card', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final container = await pumpApp(tester);

    await searchFor(tester, 'fallas');
    await tester.tap(find.text('Las Fallas'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Save this festival'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    expect(container.read(savedIdsProvider).valueOrNull, contains('las-fallas'));

    await tester.tap(find.byTooltip('Back to festivals'));
    await tester.pumpAndSettle();

    final card = tester.widget<FestivalCard>(
      find.byWidgetPredicate(
        (w) => w is FestivalCard && w.festival.id == 'las-fallas',
      ),
    );
    expect(card.saved, isTrue);
  });

  testWidgets('a link to an unknown festival says so instead of failing', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final container = await pumpApp(tester);

    container.read(routerProvider).go(FestivalScreen.pathFor('not-a-festival'));
    await tester.pumpAndSettle();

    expect(find.text('That festival is not in the guide'), findsOneWidget);

    await tester.tap(find.text('Browse festivals'));
    await tester.pumpAndSettle();

    expect(find.byType(FestivalCard), findsWidgets);
  });
}
