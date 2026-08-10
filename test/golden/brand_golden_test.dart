@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/core/theme/app_theme.dart';
import 'package:lanterngame/core/widgets/brand_lockup.dart';
import 'package:lanterngame/core/widgets/stage_backdrop.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(loadBundledFonts);

  for (final (name, size, scale) in [
    ('portrait', const Size(390, 844), 1.0),
    ('landscape', const Size(844, 390), 0.62),
  ]) {
    testWidgets('stage backdrop — $name', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.night(),
            home: Scaffold(
              body: StageBackdrop(
                child: Center(child: BrandLockup(scale: scale)),
              ),
            ),
          ),
        ),
      );
      await settleImages(tester);

      await expectLater(
        find.byType(StageBackdrop),
        matchesGoldenFile('backdrop_$name.png'),
      );
    });
  }
}
