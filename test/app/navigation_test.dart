import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/route_not_found_screen.dart';
import 'package:lanterngame/app/router.dart';
import 'package:lanterngame/app/sections.dart';
import 'package:lanterngame/core/widgets/lantern_rail.dart';

import '../support/pump.dart';

void main() {
  testWidgets('opens on the festivals section', (tester) async {
    await pumpApp(tester);

    expect(find.text('Festivals'), findsWidgets);
    expect(find.byType(LanternRail), findsOneWidget);
  });

  testWidgets('the rail moves between every section', (tester) async {
    await pumpApp(tester);

    for (final section in AppSection.values.skip(1)) {
      await tester.tap(find.byIcon(section.icon));
      await tester.pumpAndSettle();
      expect(
        find.text(section.label),
        findsWidgets,
        reason: 'expected to land on ${section.label}',
      );
    }
  });

  testWidgets('the rail stays mounted across section changes', (tester) async {
    await pumpApp(tester);
    final railBefore = tester.widget<LanternRail>(find.byType(LanternRail));

    await tester.tap(find.byIcon(AppSection.trips.icon));
    await tester.pumpAndSettle();

    // The shell — and therefore scroll position and branch state — survives.
    expect(find.byType(LanternRail), findsOneWidget);
    expect(railBefore.currentIndex, AppSection.catalog.index);
    expect(
      tester.widget<LanternRail>(find.byType(LanternRail)).currentIndex,
      AppSection.trips.index,
    );
  });

  testWidgets('an unknown link lands on a page that offers a way back', (
    tester,
  ) async {
    final container = await pumpApp(tester);

    container.read(routerProvider).go('/no-such-place');
    // The lantern on this screen flickers forever by design, so the frames are
    // advanced explicitly rather than settled.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(RouteNotFoundScreen), findsOneWidget);
    expect(find.text('/no-such-place'), findsOneWidget);

    await tester.tap(find.text('Go to festivals'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LanternRail), findsOneWidget);
  });
}
