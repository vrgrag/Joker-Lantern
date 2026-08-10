@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/core/theme/app_theme.dart';
import 'package:lanterngame/dev/design_system_gallery.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(loadBundledFonts);

  for (final (name, theme, night) in [
    ('night', AppTheme.night(), true),
    ('day', AppTheme.day(), false),
  ]) {
    testWidgets('design system gallery — $name', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(390 * 2, 1640 * 2);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ProviderScope(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: DesignSystemGallery(initialNight: night),
            ),
          ),
        ),
      );
      await settleImages(tester);

      await expectLater(
        find.byType(DesignSystemGallery),
        matchesGoldenFile('gallery_$name.png'),
      );
    });
  }
}
