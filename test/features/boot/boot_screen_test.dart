import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/core/widgets/lantern_rail.dart';
import 'package:lanterngame/features/boot/application/boot_controller.dart';
import 'package:lanterngame/features/boot/domain/boot_step.dart';
import 'package:lanterngame/features/boot/presentation/boot_screen.dart';

import '../../support/pump.dart';

Override withSteps(List<BootStep> steps) =>
    bootStepsProvider.overrideWithValue(steps);

void main() {
  testWidgets('start-up runs and hands over to the app', (tester) async {
    await pumpApp(
      tester,
      booted: false,
      overrides: [
        withSteps([
          BootStep(
            id: 'quick',
            label: 'Lighting the stage',
            weight: 1,
            run: (report) async => report(1),
          ),
        ]),
      ],
    );

    await tester.pumpAndSettle();

    expect(find.byType(BootScreen), findsNothing);
    expect(find.byType(LanternRail), findsOneWidget);
  });

  testWidgets('the bar never claims 100% while work is still running', (
    tester,
  ) async {
    final blocker = Completer<void>();
    await pumpApp(
      tester,
      booted: false,
      overrides: [
        withSteps([
          BootStep(
            id: 'blocked',
            label: 'Lighting the stage',
            weight: 1,
            run: (report) async {
              report(1);
              await blocker.future;
            },
          ),
        ]),
      ],
    );

    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(BootScreen), findsOneWidget);
    expect(find.text('100%'), findsNothing);
    expect(find.text('99%'), findsOneWidget);
    expect(find.text('Lighting the stage'), findsOneWidget);

    blocker.complete();
    await tester.pumpAndSettle();

    expect(find.byType(LanternRail), findsOneWidget);
  });

  testWidgets('a failure is reported with a working retry', (tester) async {
    var attempt = 0;
    await pumpApp(
      tester,
      booted: false,
      overrides: [
        withSteps([
          BootStep(
            id: 'flaky',
            label: 'Reading your settings',
            weight: 1,
            run: (report) async {
              if (attempt++ == 0) throw StateError('storage unavailable');
              report(1);
            },
          ),
        ]),
      ],
    );

    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Start-up did not finish'), findsOneWidget);
    expect(find.textContaining('reading your settings'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(LanternRail), findsOneWidget);
  });
}
