@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/sections.dart';

import '../support/fonts.dart';
import '../support/pump.dart';

void main() {
  setUpAll(loadBundledFonts);

  for (final section in [AppSection.catalog, AppSection.profile]) {
    testWidgets('app shell — ${section.name}', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      addTearDown(tester.view.reset);

      await pumpApp(tester);

      if (section != AppSection.catalog) {
        await tester.tap(find.byIcon(section.icon));
        await tester.pumpAndSettle();
      }
      await settleImages(tester);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('shell_${section.name}.png'),
      );
    });
  }
}
