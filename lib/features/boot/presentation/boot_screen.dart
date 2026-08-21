import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_assets.dart';
import '../../../core/platform/orientation_policy.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/brand_lockup.dart';
import '../../../core/widgets/filament_progress.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../application/boot_controller.dart';
import '../domain/boot_step.dart';

class BootScreen extends ConsumerStatefulWidget {
  const BootScreen({super.key});

  static const path = '/boot';

  static const _smoothMs = Duration(milliseconds: 260);

  @override
  ConsumerState<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends ConsumerState<BootScreen> {
  double _target = 0.0;
  double _floor = 0.0;
  bool _handedOff = false;

  @override
  void initState() {
    super.initState();
    // If a previous run parked the bar mid-way (offline retry from the
    // remote-content path), pick up visually from the same mark instead of
    // sliding back to zero. The provider default is zero, so the whitelabel
    // path keeps its original behaviour.
    _floor = ref.read(bootResumeFloorProvider).clamp(0.0, 1.0);
    _target = _floor;
    OrientationPolicy.allowAll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(bootControllerProvider.notifier).start();
    });
  }

  void _onBootState(BootState? _, BootState next) {
    if (next.phase == BootPhase.idle) {
      // Don't slide back below the resume floor; the retry flow relies on the
      // bar staying at 30 % while the earlier (already-done) steps replay.
      setState(() => _target = _floor);
      return;
    }
    final real = next.isReady ? 1.0 : next.progress.clamp(0.0, 0.99);
    if (real > _target) setState(() => _target = real);
  }

  void _handOff() {
    if (_handedOff) return;
    _handedOff = true;
    unawaited(OrientationPolicy.portraitOnly());
    // The bar just reached the end honestly — clear the resume mark so the
    // next mount (should there ever be one in the same session) starts at
    // zero again.
    ref.read(bootResumeFloorProvider.notifier).state = 0;
    ref.read(bootHandoffProvider.notifier).state = true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BootState>(bootControllerProvider, _onBootState);
    final state = ref.watch(bootControllerProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0C0514),
      body: OrientationBuilder(
        builder: (context, orientation) {
          final portrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: [
              // ── Фоновое изображение ──────────────────────────────────────
              Image.asset(
                portrait
                    ? AppAssets.stagePortrait
                    : AppAssets.stageLandscape,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                // Пока арт ещё не декодирован показываем чёрный фон,
                // а не пустое место.
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: Color(0xFF0C0514)),
              ),

              // ── Скрим: затемняет арт снизу чтобы текст читался ──────────
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x22000000), // вверх — почти прозрачный
                      Color(0x66000000), // середина
                      Color(0xCC0C0514), // низ — почти непрозрачный
                    ],
                    stops: [0.0, 0.4, 1.0],
                  ),
                ),
              ),

              // ── Контент ──────────────────────────────────────────────────
              SafeArea(
                child: Padding(
                  padding: Insets.page.copyWith(
                    top: portrait ? Gap.xl : Gap.lg,
                    bottom: portrait ? Gap.xxxl : Gap.xl,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        children: [
                          // Логотип — центр экрана
                          const Spacer(flex: 3),
                          BrandLockup(scale: portrait ? 1.0 : 0.65),
                          const Spacer(flex: 2),

                          // ── Нижняя панель: прогресс + лейбл ─────────────
                          if (state.hasFailed)
                            _BootFailure(state: state)
                          else
                            _ProgressFooter(
                              target: _target,
                              initial: _floor,
                              label: state.label,
                              smooth: BootScreen._smoothMs,
                              reduceMotion: reduceMotion,
                              onEnd: () {
                                if (_target >= 1.0) _handOff();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Нижняя часть сплеша: прогресс-бар + анимированный "Loading..." + название
/// текущего шага.
class _ProgressFooter extends StatefulWidget {
  const _ProgressFooter({
    required this.target,
    required this.initial,
    required this.label,
    required this.smooth,
    required this.reduceMotion,
    required this.onEnd,
  });

  final double target;

  /// Value the bar should show on first paint, before any state update.
  ///
  /// Non-zero on the retry flow so the bar picks up visually from the abort
  /// mark instead of animating from zero to that mark all over again.
  final double initial;
  final String label;
  final Duration smooth;
  final bool reduceMotion;
  final VoidCallback onEnd;

  @override
  State<_ProgressFooter> createState() => _ProgressFooterState();
}

class _ProgressFooterState extends State<_ProgressFooter> {
  static const _dotStates = ['.', '..', '...'];
  int _dotIndex = 0;
  late Timer _dotTimer;
  late final double _tweenBegin = widget.initial;

  @override
  void initState() {
    super.initState();
    _dotTimer = Timer.periodic(
      const Duration(milliseconds: 420),
      (_) => setState(() => _dotIndex = (_dotIndex + 1) % _dotStates.length),
    );
  }

  @override
  void dispose() {
    _dotTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final dots = widget.reduceMotion ? '...' : _dotStates[_dotIndex];
    final isReady = widget.target >= 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Прогресс-бар ───────────────────────────────────────────────────
        TweenAnimationBuilder<double>(
          // First mount uses [_tweenBegin] as the visible starting value.
          // On subsequent rebuilds TweenAnimationBuilder ignores the tween's
          // begin and animates from the current value to the new end, so this
          // captured floor only matters for the very first frame — exactly
          // when we want to skip the "0 → floor" refill.
          tween: Tween(begin: _tweenBegin, end: widget.target),
          duration: widget.reduceMotion ? Duration.zero : widget.smooth,
          curve: Curves.easeOut,
          onEnd: widget.onEnd,
          builder: (context, animated, _) => FilamentProgress(
            value: animated,
            // Лейбл не передаём — выводим отдельно ниже с анимацией точек
          ),
        ),

        Gap.vMd,

        // ── "Loading..." / название шага ───────────────────────────────────
        Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Align(
                  key: ValueKey(widget.label),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.label.isEmpty ? '' : widget.label,
                    style: context.texts.bodySmall!.copyWith(
                      color: t.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            Gap.hMd,
            if (!isReady)
              _LoadingText(dots: dots)
            else
              Text(
                'Ready',
                style: context.texts.labelMedium!.copyWith(color: t.accent),
              ),
          ],
        ),
      ],
    );
  }
}

/// «Loading» с циклически меняющимися точками.
class _LoadingText extends StatelessWidget {
  const _LoadingText({required this.dots});

  final String dots;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    // Ширина фиксирована под "Loading..." чтобы текст не прыгал по X
    return SizedBox(
      width: 78,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            'Loading',
            style: context.texts.labelMedium!.copyWith(
              color: t.accent,
              letterSpacing: 0.4,
            ),
          ),
          // Точки занимают фиксированное место — текст не сдвигается
          SizedBox(
            width: 20,
            child: Text(
              dots,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppPalette.gold,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BootFailure extends ConsumerWidget {
  const _BootFailure({required this.state});

  final BootState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final step = state.failedStep?.toLowerCase() ?? 'starting up';

    return GildedPanel(
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, color: t.danger),
              Gap.hMd,
              Expanded(
                child: Text(
                  'Start-up did not finish',
                  style: context.texts.titleMedium,
                ),
              ),
            ],
          ),
          Gap.vSm,
          Text(
            'Joker Lantern stopped while $step. Nothing was lost, and trying '
            'again is safe.',
            style: context.texts.bodySmall,
          ),
          Gap.vLg,
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () =>
                  ref.read(bootControllerProvider.notifier).retry(),
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('Try again'),
            ),
          ),
        ],
      ),
    );
  }
}
