import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/faceted_border.dart';
import '../../../../core/theme/lantern_theme.dart';
import '../../application/catalog_providers.dart';
import '../../domain/festival_catalog.dart';
import 'month_strip.dart';

/// Search box and filters for the catalogue.
///
/// Kind is always visible because it is the filter people reach for first.
/// Month and region fold away behind a control that shows how many are on, so
/// the list stays the largest thing on the screen.
class CatalogFilters extends ConsumerStatefulWidget {
  const CatalogFilters({super.key});

  @override
  ConsumerState<CatalogFilters> createState() => _CatalogFiltersState();
}

class _CatalogFiltersState extends ConsumerState<CatalogFilters> {
  final _controller = TextEditingController();
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(catalogQueryProvider).text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  CatalogQueryNotifier get _query => ref.read(catalogQueryProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(catalogQueryProvider);
    final catalog = ref.watch(catalogProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SearchWell(
          controller: _controller,
          onChanged: _query.setText,
          onClear: () {
            _controller.clear();
            _query.setText('');
          },
        ),
        Gap.vMd,
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            children: [
              for (final kind in catalog.kinds) ...[
                FilterChip(
                  label: Text(kind.label),
                  tooltip: kind.description,
                  selected: query.kind == kind,
                  onSelected: (_) => _query.toggleKind(kind),
                ),
                Gap.hSm,
              ],
            ],
          ),
        ),
        Gap.vSm,
        Row(
          children: [
            TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(
                _expanded ? Icons.expand_less_rounded : Icons.tune_rounded,
                size: 20,
              ),
              label: Text(
                query.activeFilters == 0
                    ? 'When and where'
                    : 'When and where (${query.activeFilters})',
              ),
            ),
            const Spacer(),
            if (query.activeFilters > 0)
              TextButton(
                onPressed: _query.clearFilters,
                child: const Text('Clear'),
              ),
          ],
        ),
        AnimatedSize(
          duration: Motion.quick,
          curve: Motion.enter,
          alignment: Alignment.topCenter,
          child: _expanded
              ? _RefineArea(query: query, catalog: catalog, onQuery: _query)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _RefineArea extends StatelessWidget {
  const _RefineArea({
    required this.query,
    required this.catalog,
    required this.onQuery,
  });

  final CatalogQuery query;
  final FestivalCatalog catalog;
  final CatalogQueryNotifier onQuery;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Gap.vSm,
        Text(
          'MONTH',
          style: context.texts.labelSmall!.eyebrow.copyWith(color: t.textFaint),
        ),
        Gap.vSm,
        Row(
          children: [
            for (var month = 1; month <= 12; month++)
              Expanded(
                child: _MonthKey(
                  month: month,
                  selected: query.month == month,
                  onTap: () => onQuery.toggleMonth(month),
                ),
              ),
          ],
        ),
        Gap.vLg,
        Text(
          'REGION',
          style: context.texts.labelSmall!.eyebrow.copyWith(color: t.textFaint),
        ),
        Gap.vSm,
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final continent in catalog.continents)
              FilterChip(
                label: Text(continent.label),
                selected: query.continent == continent,
                onSelected: (_) => onQuery.toggleContinent(continent),
              ),
          ],
        ),
        Gap.vSm,
      ],
    );
  }
}

/// One month, as a narrow key in a twelve-key row.
class _MonthKey extends StatelessWidget {
  const _MonthKey({
    required this.month,
    required this.selected,
    required this.onTap,
  });

  final int month;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Semantics(
      button: true,
      selected: selected,
      label: monthName(month),
      excludeSemantics: true,
      child: Tooltip(
        message: monthName(month),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.sm),
          child: Container(
            height: TouchTarget.min,
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: selected ? t.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.sm),
              border: Border.all(
                color: selected ? t.outlineStrong : t.outline,
              ),
            ),
            child: Text(
              monthName(month).substring(0, 1),
              style: context.texts.labelMedium!.copyWith(
                color: selected ? t.accent : t.textFaint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchWell extends StatelessWidget {
  const _SearchWell({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: t.surfaceSunken,
        shape: FacetedBorder(
          radius: Radii.md,
          facet: 12,
          facets: Facets.diagonal,
          side: BorderSide(color: t.outline),
        ),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: context.texts.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Search festivals, cities, countries',
          prefixIcon: Icon(Icons.search_rounded, color: t.textFaint, size: 20),
          suffixIcon: ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: onClear,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    tooltip: 'Clear search',
                  ),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: Gap.md),
        ),
      ),
    );
  }
}
