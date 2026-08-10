import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import '../theme/lantern_theme.dart';

/// Горизонтальная полоса загрузки, заполняющаяся слева направо.
///
/// [value] от 0.0 до 1.0 — уже сглаженное значение от вызывающей стороны.
/// Виджет сам не добавляет никакой анимации: он рисует ровно то что получает.
/// Это гарантирует, что полоса никогда не покажет больше реально выполненной
/// работы.
class FilamentProgress extends StatelessWidget {
  const FilamentProgress({
    super.key,
    required this.value,
    this.label,
    this.trackHeight = 8,
  });

  final double value;
  final String? label;
  final double trackHeight;

  /// Процент: показываем 99 максимум пока не получим ровно 1.0,
  /// чтобы "100%" появилось только вместе с реальной готовностью.
  int get _percent =>
      value >= 1.0 ? 100 : (value * 100).floor().clamp(0, 99);

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final total = constraints.maxWidth;
            final filled = (total * value.clamp(0.0, 1.0)).clamp(0.0, total);
            final r = Radius.circular(trackHeight / 2);

            return SizedBox(
              height: trackHeight,
              child: Stack(
                children: [
                  // Фон трека
                  Container(
                    decoration: BoxDecoration(
                      color: t.surfaceSunken,
                      borderRadius: BorderRadius.all(r),
                      border: Border.all(color: t.outline, width: 0.5),
                    ),
                  ),
                  // Заполненная часть
                  if (filled > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: filled,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppPalette.goldDeep,
                              AppPalette.gold,
                              AppPalette.goldBright,
                            ],
                            stops: [0.0, 0.55, 1.0],
                          ),
                          borderRadius: BorderRadius.only(
                            topLeft: r,
                            bottomLeft: r,
                            // Правый угол скруглён только когда бар не дошёл
                            // до конца — иначе просто закрывает трек целиком.
                            topRight:
                                filled >= total - 1 ? r : Radius.zero,
                            bottomRight:
                                filled >= total - 1 ? r : Radius.zero,
                          ),
                          // Свечение на ночной теме
                          boxShadow: t.isNight
                              ? [
                                  BoxShadow(
                                    color: AppPalette.glow
                                        .withValues(alpha: 0.45),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  // Яркий «огонь» на переднем крае
                  if (filled > 4 && filled < total - 2 && t.isNight)
                    Positioned(
                      left: filled - trackHeight * 0.6,
                      top: 0,
                      bottom: 0,
                      width: trackHeight * 1.2,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(trackHeight),
                          gradient: RadialGradient(
                            colors: [
                              AppPalette.goldBright,
                              AppPalette.glow.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        Gap.vMd,
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                label ?? '',
                style: context.texts.bodySmall!
                    .copyWith(color: t.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Gap.hMd,
            Text(
              '$_percent%',
              style: context.texts.labelLarge!.tabular
                  .copyWith(color: t.accent),
            ),
          ],
        ),
      ],
    );
  }
}
