import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/boot_step.dart';
import 'boot_steps.dart';

final bootStepsProvider = Provider<List<BootStep>>(
  (ref) => defaultBootSteps(ref),
);

final bootControllerProvider = NotifierProvider<BootController, BootState>(
  BootController.new,
);

/// Drives start-up and publishes how far it has actually got.
///
/// The published [BootState.progress] is the sum of the weights of completed
/// work — it is never a timer and never anticipates a step that has not
/// finished. Smoothing belongs to the view; truth belongs here.
class BootController extends Notifier<BootState> {
  /// Highest progress the controller will publish while work is still in
  /// flight.
  ///
  /// The last step reports itself finished before its future returns, which
  /// would otherwise put the bar at a full 100% while the app is not yet
  /// usable. Holding just short of the end preserves the invariant that
  /// `progress == 1` implies [BootPhase.ready].
  static const _ceilingWhileRunning = 0.999;

  bool _running = false;
  bool _aborted = false;

  @override
  BootState build() => const BootState.idle();

  Future<void> start() async {
    if (_running) return;
    _running = true;
    _aborted = false;

    final steps = ref.read(bootStepsProvider);
    final totalWeight = steps.fold<double>(0, (sum, step) => sum + step.weight);

    state = BootState(
      phase: BootPhase.running,
      progress: 0,
      label: steps.first.label,
    );

    var completed = 0.0;
    try {
      for (final step in steps) {
        // A previously-running step may have signalled that the launch is
        // over — e.g. the remote-content path went straight to offline and
        // there is no point spending the remaining tens of seconds pretending
        // to load. Break cleanly instead.
        if (_aborted) break;
        state = state.copyWith(label: step.label);
        final share = step.weight / totalWeight;

        await step.run((fraction) {
          final within = fraction.clamp(0.0, 1.0) * share;
          _publish(completed + within);
        });

        completed += share;
        _publish(completed);
      }
    } catch (error, stack) {
      _running = false;
      debugPrint('Boot failed during "${state.label}": $error\n$stack');
      state = state.copyWith(
        phase: BootPhase.failed,
        failedStep: state.label,
        error: error,
      );
      return;
    }

    _running = false;
    state = state.copyWith(
      phase: BootPhase.ready,
      progress: 1,
      label: 'Ready',
    );
  }

  void _publish(double progress) {
    state = state.copyWith(
      progress: progress.clamp(0.0, _ceilingWhileRunning),
    );
  }

  /// Re-runs start-up after a failure, from the beginning.
  Future<void> retry() {
    state = const BootState.idle();
    return start();
  }

  /// Signals cooperative early exit from the current run. Used by the
  /// remote-content path when it decides start-up is done long before the
  /// remaining heavy steps would matter; no effect if start-up already
  /// finished.
  void abort() {
    _aborted = true;
  }
}

/// True once the launch screen has finished drawing its completion and handed
/// control to the app.
///
/// This is deliberately separate from [BootState.isReady]: the work being done
/// and the screen being finished with it are different moments, and routing on
/// the first would swap the screen away before the bar ever reached the end.
final bootHandoffProvider = StateProvider<bool>((ref) => false);

/// Bridges the handoff to `GoRouter`, which needs a [Listenable] to know when
/// to re-evaluate its redirects.
final bootRefreshProvider = Provider<ValueNotifier<bool>>((ref) {
  final notifier = ValueNotifier(ref.read(bootHandoffProvider));
  ref.listen<bool>(bootHandoffProvider, (_, next) => notifier.value = next);
  ref.onDispose(notifier.dispose);
  return notifier;
});
