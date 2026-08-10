import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/features/boot/application/boot_controller.dart';
import 'package:lanterngame/features/boot/domain/boot_step.dart';

BootStep step(
  String id,
  double weight, {
  int reports = 1,
  Object? throws,
  Completer<void>? blockOn,
}) => BootStep(
  id: id,
  label: 'Doing $id',
  weight: weight,
  run: (report) async {
    if (throws != null) throw throws;
    for (var i = 1; i <= reports; i++) {
      report(i / reports);
    }
    if (blockOn != null) await blockOn.future;
  },
);

ProviderContainer containerWith(List<BootStep> steps) {
  final container = ProviderContainer(
    overrides: [bootStepsProvider.overrideWithValue(steps)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('progress only ever moves forward', () async {
    final container = containerWith([
      step('a', 1, reports: 4),
      step('b', 3, reports: 6),
      step('c', 2, reports: 2),
    ]);

    final seen = <double>[];
    container.listen<BootState>(
      bootControllerProvider,
      (_, next) => seen.add(next.progress),
      fireImmediately: true,
    );

    await container.read(bootControllerProvider.notifier).start();

    expect(seen, isNotEmpty);
    for (var i = 1; i < seen.length; i++) {
      expect(
        seen[i],
        greaterThanOrEqualTo(seen[i - 1]),
        reason: 'progress went backwards at index $i: $seen',
      );
    }
    expect(seen.last, 1);
  });

  test('weights are relative, not shares of the whole', () async {
    // One unit against three: the first step must land at a quarter, whatever
    // the absolute numbers are.
    final container = containerWith([step('a', 1), step('b', 3)]);

    final seen = <double>[];
    container.listen<BootState>(
      bootControllerProvider,
      (_, next) => seen.add(next.progress),
    );

    await container.read(bootControllerProvider.notifier).start();

    expect(seen, contains(closeTo(0.25, 1e-9)));
    expect(seen.last, 1);
  });

  test('full progress is never reported before the work is done', () async {
    final blocker = Completer<void>();
    final container = containerWith([
      step('a', 1),
      step('b', 1, blockOn: blocker),
    ]);

    final states = <BootState>[];
    container.listen<BootState>(
      bootControllerProvider,
      (_, next) => states.add(next),
    );

    final run = container.read(bootControllerProvider.notifier).start();
    await Future<void>.delayed(Duration.zero);

    // The final step has reported itself finished but has not returned.
    expect(container.read(bootControllerProvider).isReady, isFalse);
    for (final state in states) {
      if (state.progress >= 1) {
        expect(
          state.isReady,
          isTrue,
          reason: 'reached 100% while still ${state.label}',
        );
      }
    }

    blocker.complete();
    await run;
    expect(container.read(bootControllerProvider).isReady, isTrue);
  });

  test('a failing step is reported by name and can be retried', () async {
    var attempt = 0;
    final container = containerWith([
      step('a', 1),
      BootStep(
        id: 'flaky',
        label: 'Opening the database',
        weight: 1,
        run: (report) async {
          if (attempt++ == 0) throw StateError('disk unavailable');
          report(1);
        },
      ),
    ]);

    await container.read(bootControllerProvider.notifier).start();

    final failed = container.read(bootControllerProvider);
    expect(failed.hasFailed, isTrue);
    expect(failed.failedStep, 'Opening the database');
    expect(failed.error, isStateError);
    expect(failed.progress, lessThan(1));

    await container.read(bootControllerProvider.notifier).retry();

    final recovered = container.read(bootControllerProvider);
    expect(recovered.isReady, isTrue);
    expect(recovered.progress, 1);
  });

  test('overlapping starts do not run the work twice', () async {
    var runs = 0;
    final container = containerWith([
      BootStep(
        id: 'counted',
        label: 'Counting',
        weight: 1,
        run: (report) async {
          runs++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          report(1);
        },
      ),
    ]);

    final notifier = container.read(bootControllerProvider.notifier);
    await Future.wait([notifier.start(), notifier.start()]);

    expect(runs, 1);
  });
}
