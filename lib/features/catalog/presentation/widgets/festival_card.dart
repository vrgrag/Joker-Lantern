import 'package:flutter/material.dart';

import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/lantern_theme.dart';
import '../../../../core/widgets/gilded_panel.dart';
import '../../domain/festival.dart';
import 'month_strip.dart';

/// One festival, as it appears in a list.
///
/// Carries the four things a traveller sorts on — what it is, where it is,
/// when it is, and why it might be worth the flight — and nothing else.
class FestivalCard extends StatelessWidget {
  const FestivalCard({
    super.key,
    required this.festival,
    required this.onTap,
    this.saved = false,
  });

  final Festival festival;
  final VoidCallback onTap;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;
    final texts = context.texts;

    return GildedPanel(
      onTap: onTap,
      padding: Insets.panelWide,
      semanticLabel:
          '${festival.name}, ${festival.place}. '
          '${festival.kind.label} in ${monthsLabel(festival.months)}.'
          '${saved ? ' Saved.' : ''}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  festival.kind.label.toUpperCase(),
                  style: texts.labelSmall!.eyebrow.copyWith(color: t.accent),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (saved)
                Icon(Icons.bookmark_rounded, size: 16, color: t.accent),
            ],
          ),
          Gap.vXs,
          Text(
            festival.name,
            style: texts.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.vXs,
          Text(
            festival.place,
            style: texts.bodySmall!.copyWith(color: t.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.vMd,
          Text(
            festival.tagline,
            style: texts.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.vLg,
          MonthStrip(months: festival.months),
        ],
      ),
    );
  }
}
