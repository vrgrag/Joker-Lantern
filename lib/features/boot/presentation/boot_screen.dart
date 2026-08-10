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
  bool _handedOff = false;

  @override
  void initState() {
    super.initState();
    OrientationPolicy.allowAll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(bootControllerProvider.notifier).start();
    });
  }

  void _onBootState(BootState? _, BootState next) {
    if (next.phase == BootPhase.idle) {
      setState(() => _target = 0.0);
      return;
    }
    final real = next.isReady ? 1.0 : next.progress.clamp(0.0, 0.99);
    if (real > _target) setState(() => _target = real);
  }

  void _handOff() {
    if (_handedOff) return;
    _handedOff = true;
    unawaited(OrientationPolicy.portraitOnly());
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
    required this.label,
    required this.smooth,
    required this.reduceMotion,
    required this.onEnd,
  });

  final double target;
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
          tween: Tween(begin: 0.0, end: widget.target),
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
