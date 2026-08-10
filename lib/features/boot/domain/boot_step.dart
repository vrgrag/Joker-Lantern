/// Reports how far through a single step the work has got, from 0 to 1.
///
/// Long steps call this repeatedly so the bar keeps moving inside a step
/// instead of jumping from one step boundary to the next.
typedef ReportProgress = void Function(double fraction);

/// One unit of start-up work.
///
/// Steps are declared with a relative [weight] rather than a share of the
/// total, so a new step can be added without rebalancing the existing ones —
/// the controller normalises the weights it is given.
class BootStep {
  const BootStep({
    required this.id,
    required this.label,
    required this.weight,
    required this.run,
  }) : assert(weight > 0, 'A step with no weight cannot move the bar');

  final String id;

  /// Shown under the progress bar while the step is running. Written as a
  /// statement of what is happening, not as a percentage.
  final String label;

  final double weight;

  final Future<void> Function(ReportProgress report) run;
}

enum BootPhase { idle, running, ready, failed }

class BootState {
  const BootState({
    required this.phase,
    required this.progress,
    required this.label,
    this.failedStep,
    this.error,
  });

  const BootState.idle()
    : phase = BootPhase.idle,
      progress = 0,
      label = '',
      failedStep = null,
      error = null;

  final BootPhase phase;

  /// Fraction of the declared work that has actually completed, 0 to 1. This
  /// is the truth the bar is drawn from; it never runs ahead of the work.
  final double progress;

  final String label;
  final String? failedStep;
  final Object? error;

  bool get isReady => phase == BootPhase.ready;
  bool get hasFailed => phase == BootPhase.failed;

  BootState copyWith({
    BootPhase? phase,
    double? progress,
    String? label,
    String? failedStep,
    Object? error,
  }) => BootState(
    phase: phase ?? this.phase,
    progress: progress ?? this.progress,
    label: label ?? this.label,
    failedStep: failedStep ?? this.failedStep,
    error: error ?? this.error,
  );
}
