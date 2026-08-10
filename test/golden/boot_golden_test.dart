@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/features/boot/application/boot_controller.dart';
import 'package:lanterngame/features/boot/domain/boot_step.dart';
import 'package:lanterngame/features/boot/presentation/boot_screen.dart';

import '../support/fonts.dart';
import '../support/pump.dart';

void main() {
  setUpAll(loadBundledFonts);

  for (final (name, size) in [
    ('portrait', const Size(390, 844)),
    ('landscape', const Size(844, 390)),
  ]) {
    testWidgets('launch screen — $name', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = size * 2;
      addTearDown(tester.view.reset);

      // Parked partway through a step so the bar can be reviewed mid-travel.
      final held = Completer<void>();
      addTearDown(held.complete);

      await pumpApp(
        tester,
        booted: false,
        overrides: [
          bootStepsProvider.overrideWithValue([
            BootStep(
              id: 'held',
              label: 'Lighting the stage',
              weight: 1,
              run: (report) async {
                report(0.62);
                await held.future;
              },
            ),
          ]),
        ],
      );
      await settleImages(tester);

      await expectLater(
        find.byType(BootScreen),
        matchesGoldenFile('boot_$name.png'),
      );
    });
  }
}
