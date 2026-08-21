import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../application/catalog_providers.dart';
import '../domain/festival.dart';
import 'phrases_screen.dart';
import 'widgets/festival_sections.dart';
import 'widgets/month_strip.dart';
import '../../trips/presentation/new_trip_screen.dart';

/// Everything the app knows about one festival.
///
/// The whole page is bundled text: it opens identically on a plane, and there
/// is no state in which a section is missing while something loads.
class FestivalScreen extends ConsumerWidget {
  const FestivalScreen({super.key, required this.id});

  final String id;

  static String pathFor(String id) => '/catalog/festival/$id';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final festival = ref.watch(festivalByIdProvider(id));
    final t = context.lantern;

    if (festival == null) return _MissingFestival(id: id);

    final saved =
        ref.watch(savedIdsProvider).valueOrNull?.contains(id) ?? false;

    return Scaffold(
      backgroundColor: t.canvas,
      extendBody: true,
      body: StageBackground(
        lightSource: const Alignment(0, -0.85),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: Insets.page.copyWith(top: Gap.sm, bottom: Gap.lg),
                sliver: SliverToBoxAdapter(
                  child: _Header(festival: festival, saved: saved),
                ),
              ),
              SliverPadding(
                padding: Insets.page,
                sliver: SliverList.list(
                  children: [
                    _Facts(festival: festival),
                    Gap.vXl,
                    Text(festival.summary, style: context.texts.bodyLarge),

                    FestivalSection(
                      title: 'When it happens',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(festival.timing, style: context.texts.bodyMedium),
                          Gap.vMd,
                          Text(
                            festival.bestTime,
                            style: context.texts.bodyMedium,
                          ),
                        ],
                      ),
                    ),

                    FestivalSection(
                      title: 'Where it comes from',
                      child: Text(
                        festival.history,
                        style: context.texts.bodyMedium,
                      ),
                    ),

                    FestivalSection(
                      title: 'What you will see',
                      child: BulletList(items: festival.traditions),
                    ),

                    FestivalSection(
                      title: 'What to wear',
                      child: Text(
                        festival.dress,
                        style: context.texts.bodyMedium,
                      ),
                    ),

                    FestivalSection(
                      title: 'Etiquette',
                      child: EtiquetteList(rules: festival.etiquette),
                    ),

                    FestivalSection(
                      title: 'What it costs',
                      child: BudgetPanel(budget: festival.budget),
                    ),

                    FestivalSection(
                      title: 'Worth knowing in ${festival.language}',
                      child: PhraseList(phrases: festival.phrases),
                    ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 128)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.festival, required this.saved});

  final Festival festival;
  final bool saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Back to festivals',
              style: IconButton.styleFrom(foregroundColor: t.textSecondary),
            ),
            const Spacer(),
            if (festival.phrases.isNotEmpty) ...[
              IconButton(
                onPressed: () =>
                    context.push(PhrasesScreen.pathFor(festival.id)),
                icon: const Icon(Icons.translate_rounded),
                tooltip: 'Phrase pocket',
                style: IconButton.styleFrom(foregroundColor: t.textSecondary),
              ),
              Gap.hXs,
            ],
            IconButton(
              onPressed: () =>
                  context.push(NewTripScreen.pathForFestival(festival.id)),
              icon: const Icon(Icons.luggage_rounded),
              tooltip: 'Plan a trip to this festival',
              style: IconButton.styleFrom(foregroundColor: t.textSecondary),
            ),
            Gap.hXs,
            IconButton.filledTonal(
              onPressed: () =>
                  ref.read(saveControllerProvider).toggle(festival.id),
              icon: Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              ),
              tooltip: saved ? 'Remove from saved' : 'Save this festival',
              style: IconButton.styleFrom(
                foregroundColor: saved ? t.accent : t.textSecondary,
                backgroundColor: saved ? t.accentSoft : Colors.transparent,
              ),
            ),
          ],
        ),
        Gap.vMd,
        Text(
          festival.kind.label.toUpperCase(),
          style: context.texts.labelSmall!.eyebrow.copyWith(color: t.accent),
        ),
        Gap.vSm,
        Text(festival.name, style: context.texts.displaySmall),
        Gap.vSm,
        Text(
          festival.place,
          style: context.texts.titleSmall!.copyWith(color: t.textSecondary),
        ),
        Gap.vMd,
        Text(
          festival.tagline,
          style: context.texts.bodyLarge!.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}

/// The four numbers a traveller checks before reading anything else.
class _Facts extends StatelessWidget {
  const _Facts({required this.festival});

  final Festival festival;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MonthStrip(months: festival.months),
          Gap.vLg,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FactColumn(
                  label: 'Length',
                  value: festival.durationDays == 1
                      ? 'One day'
                      : '${festival.durationDays} days',
                ),
              ),
              Expanded(
                flex: 2,
                child: FactColumn(
                  label: 'Crowd',
                  value: festival.crowd.label,
                  detail: festival.crowd.guidance,
                ),
              ),
            ],
          ),
          Gap.vMd,
          Text(
            festival.kind.description,
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ],
      ),
    );
  }
}

/// Shown when a deep link points at a festival that is not in the catalogue.
class _MissingFestival extends StatelessWidget {
  const _MissingFestival({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        child: SafeArea(
          child: Padding(
            padding: Insets.page,
            child: Center(
              child: GildedPanel(
                padding: Insets.panelWide,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'That festival is not in the guide',
                      style: context.texts.titleMedium,
                    ),
                    Gap.vSm,
                    Text(
                      'The link points to "$id", which this version of the '
                      'catalogue does not contain.',
                      style: context.texts.bodySmall,
                    ),
                    Gap.vLg,
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: () => context.go('/catalog'),
                        child: const Text('Browse festivals'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
