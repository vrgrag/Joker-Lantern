import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/app_typography.dart';
import '../theme/lantern_theme.dart';

/// Section header styled as a playbill line: a tracked uppercase eyebrow, the
/// title in the display face, and a gold rule that runs out to the edge.
class MarqueeHeading extends StatelessWidget {
  const MarqueeHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
    this.rule = true,
  });

  final String title;
  final String? eyebrow;
  final Widget? trailing;
  final bool rule;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final texts = context.texts;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: texts.labelSmall!.eyebrow.copyWith(color: t.accent),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Gap.vXs,
              ],
              Text(title, style: texts.headlineMedium),
            ],
          ),
        ),
        if (rule) ...[
          Gap.hMd,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: _GoldRule(color: t.accent),
            ),
          ),
        ],
        if (trailing != null) ...[Gap.hMd, trailing!],
      ],
    );
  }
}

class _GoldRule extends StatelessWidget {
  const _GoldRule({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.55)],
          ),
        ),
      ),
    );
  }
}
