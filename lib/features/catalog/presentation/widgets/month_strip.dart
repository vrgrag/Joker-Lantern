import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/lantern_theme.dart';

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthName(int month) => _monthNames[month - 1];

/// "February" for one month, "February–March" for a run, "May, September" for
/// months that are not adjacent.
String monthsLabel(List<int> months) {
  if (months.isEmpty) return '';
  final sorted = [...months]..sort();
  final consecutive = sorted.last - sorted.first == sorted.length - 1;
  if (sorted.length == 1) return monthName(sorted.first);
  if (consecutive) {
    return '${monthName(sorted.first)}\u2013${monthName(sorted.last)}';
  }
  return sorted.map(monthName).join(', ');
}

/// Twelve marks for the twelve months, lit where the festival falls.
///
/// A festival's date is the first thing a traveller filters on, and a shape is
/// faster to scan down a list than a word. The strip reads as a row of lamps,
/// which is the same metaphor the rest of the app runs on.
class MonthStrip extends StatelessWidget {
  const MonthStrip({
    super.key,
    required this.months,
    this.height = 14,
    this.showLabel = true,
  });

  final List<int> months;
  final double height;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Semantics(
      label: 'Held in ${monthsLabel(months)}',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: height,
            child: CustomPaint(
              painter: _MonthStripPainter(
                months: months.toSet(),
                lit: t.accent,
                unlit: t.outline,
                glow: t.isNight ? AppPalette.glow : null,
              ),
            ),
          ),
          if (showLabel) ...[
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                monthsLabel(months),
                style: context.texts.labelMedium!.copyWith(
                  color: t.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthStripPainter extends CustomPainter {
  const _MonthStripPainter({
    required this.months,
    required this.lit,
    required this.unlit,
    required this.glow,
  });

  final Set<int> months;
  final Color lit;
  final Color unlit;
  final Color? glow;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 12;
    final gap = size.width / count;
    final barWidth = gap * 0.46;

    for (var month = 1; month <= count; month++) {
      final on = months.contains(month);
      final centreX = gap * (month - 0.5);
      final barHeight = on ? size.height : size.height * 0.42;

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centreX, size.height / 2),
          width: barWidth,
          height: barHeight,
        ),
        Radius.circular(barWidth / 2),
      );

      if (on && glow != null) {
        canvas.drawRRect(
          rect.inflate(2),
          Paint()
            ..color = glow!.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      canvas.drawRRect(rect, Paint()..color = on ? lit : unlit);
    }
  }

  @override
  bool shouldRepaint(_MonthStripPainter old) =>
      old.months != months || old.lit != lit || old.unlit != unlit;
}
