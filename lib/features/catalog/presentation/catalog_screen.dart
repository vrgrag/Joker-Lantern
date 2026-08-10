import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/section_scaffold.dart';
import '../application/catalog_providers.dart';
import '../domain/festival.dart';
import 'festival_screen.dart';
import 'widgets/catalog_filters.dart';
import 'widgets/festival_card.dart';
import 'widgets/month_strip.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(catalogQueryProvider);
    final results = ref.watch(searchResultsProvider);
    final saved = ref.watch(savedIdsProvider).valueOrNull ?? const <String>{};
    final thisMonth = ref.watch(thisMonthProvider);

    return SectionScaffold(
      eyebrow: 'Carnivals and festivals of light',
      title: 'Festivals',
      lanternCluster: true,
      slivers: [
        SliverPadding(
          padding: Insets.page,
          sliver: SliverToBoxAdapter(child: const CatalogFilters()),
        ),

        // The opening shelf only appears when nothing is being searched for.
        // Once the user has an intent, showing them a second list they did not
        // ask for is noise.
        if (query.isEmpty && thisMonth.isNotEmpty) ...[
          _Heading(
            title: 'Happening in ${monthName(DateTime.now().month)}',
            count: thisMonth.length,
          ),
          _FestivalList(festivals: thisMonth, saved: saved),
          const _Heading(title: 'The whole catalogue'),
        ] else
          _Heading(
            title: results.isEmpty ? 'Nothing matches' : 'Results',
            count: results.isEmpty ? null : results.length,
          ),

        if (results.isEmpty)
          const SliverToBoxAdapter(child: _NoResults())
        else
          _FestivalList(festivals: results, saved: saved),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return SliverPadding(
      padding: Insets.page.copyWith(top: Gap.xl, bottom: Gap.md),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: context.texts.labelSmall!.eyebrow.copyWith(
                  color: t.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (count != null)
              Text(
                '$count',
                style: context.texts.labelMedium!.tabular.copyWith(
                  color: t.accent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FestivalList extends StatelessWidget {
  const _FestivalList({required this.festivals, required this.saved});

  final List<Festival> festivals;
  final Set<String> saved;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: Insets.page,
      sliver: SliverList.separated(
        itemCount: festivals.length,
        separatorBuilder: (_, _) => Gap.vMd,
        itemBuilder: (context, index) {
          final festival = festivals[index];
          return FestivalCard(
            festival: festival,
            saved: saved.contains(festival.id),
            onTap: () => context.push(FestivalScreen.pathFor(festival.id)),
          );
        },
      ),
    );
  }
}

class _NoResults extends ConsumerWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(catalogQueryProvider);

    return Padding(
      padding: Insets.page,
      child: GildedPanel(
        padding: Insets.panelWide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No festival fits that', style: context.texts.titleMedium),
            Gap.vSm,
            Text(
              query.activeFilters > 0
                  ? 'The catalogue covers every month and five continents, so '
                        'a combination this narrow usually means one filter too '
                        'many.'
                  : 'Try a country, a city, or the kind of festival you are '
                        'after — fire, lights, harvest.',
              style: context.texts.bodySmall,
            ),
            if (query.activeFilters > 0) ...[
              Gap.vLg,
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: ref.read(catalogQueryProvider.notifier).clearFilters,
                  child: const Text('Clear filters'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
