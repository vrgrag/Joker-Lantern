import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/festival.dart';
import '../../catalog/presentation/widgets/month_strip.dart';
import '../application/trips_providers.dart';
import '../domain/trip_plan.dart';
import 'trip_screen.dart';

/// Two decisions and nothing else: which festival, and which day you arrive.
///
/// Everything else a trip needs — the checklist, the budget, the phrases — is
/// already in the festival's page, so asking the user to type it again would
/// be busywork.
class NewTripScreen extends ConsumerStatefulWidget {
  const NewTripScreen({super.key, this.festivalId});

  /// When provided the festival is pre-selected so the user only needs to
  /// pick a date. Passed as a query parameter: [pathForFestival].
  final String? festivalId;

  static const path = '/trips/new';

  static String pathForFestival(String id) => '/trips/new?festival=$id';

  @override
  ConsumerState<NewTripScreen> createState() => _NewTripScreenState();
}

class _NewTripScreenState extends ConsumerState<NewTripScreen> {
  Festival? _festival;
  DateTime? _startDate;
  int _nights = 3;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final id = widget.festivalId;
    if (id != null) {
      _festival = ref.read(festivalByIdProvider(id));
    }
  }

  bool get _canSave => _festival != null && _startDate != null && !_saving;

  Future<void> _pickFestival() async {
    final catalog = ref.read(catalogProvider);
    final saved = ref.read(savedFestivalsProvider);

    final chosen = await showModalBottomSheet<Festival>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FestivalPicker(
        // Saved festivals first: if the user kept one, it is the likely answer.
        festivals: [
          ...saved,
          ...catalog.festivals.where((f) => !saved.contains(f)),
        ],
      ),
    );

    if (chosen != null) setState(() => _festival = chosen);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: DateTime(now.year + 3),
      helpText: 'The day you arrive',
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _save() async {
    final festival = _festival!;
    setState(() => _saving = true);

    final id = await ref
        .read(tripsRepositoryProvider)
        .createTrip(
          festivalId: festival.id,
          title: festival.name,
          startDate: _startDate!,
          nights: _nights,
          checklist: defaultChecklist(festival),
        );

    if (!mounted) return;
    context.pushReplacement(TripScreen.pathFor(id));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: Insets.page.copyWith(top: Gap.sm),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Cancel',
                      style: IconButton.styleFrom(
                        foregroundColor: t.textSecondary,
                      ),
                    ),
                    Gap.hSm,
                    Text('Plan a trip', style: context.texts.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: Insets.page.copyWith(top: Gap.lg, bottom: Gap.xxxl),
                  children: [
                    _Choice(
                      label: 'Festival',
                      value: _festival?.name ?? 'Choose one',
                      detail: _festival == null
                          ? null
                          : '${_festival!.place} · ${monthsLabel(_festival!.months)}',
                      onTap: _pickFestival,
                    ),
                    Gap.vMd,
                    _Choice(
                      label: 'Arriving',
                      value: _startDate == null
                          ? 'Pick a date'
                          : _formatDate(_startDate!),
                      detail: _festival == null || _startDate == null
                          ? null
                          : _timingHint(_festival!, _startDate!),
                      onTap: _pickDate,
                    ),
                    Gap.vMd,
                    _NightsPicker(
                      nights: _nights,
                      onChanged: (value) => setState(() => _nights = value),
                    ),
                    Gap.vXl,
                    if (_festival != null) _ChecklistPreview(festival: _festival!),
                  ],
                ),
              ),
              Padding(
                padding: Insets.page.copyWith(bottom: Gap.xl),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _canSave ? _save : null,
                    child: const Text('Create the trip'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day} ${monthName(date.month)} ${date.year}';

/// Warns when the chosen date falls outside the months the festival is held
/// in — the single most likely planning mistake, and one the app can see.
String _timingHint(Festival festival, DateTime date) {
  if (festival.months.contains(date.month)) {
    return 'Within the usual window for ${festival.name}.';
  }
  return '${festival.name} is normally held in '
      '${monthsLabel(festival.months)}. Check the dates for your year.';
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.onTap,
    this.detail,
  });

  final String label;
  final String value;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      onTap: onTap,
      padding: Insets.panelWide,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: context.texts.labelSmall!.eyebrow.copyWith(
                    color: t.textFaint,
                  ),
                ),
                Gap.vXs,
                Text(value, style: context.texts.titleSmall),
                if (detail != null) ...[
                  Gap.vXs,
                  Text(
                    detail!,
                    style: context.texts.bodySmall!.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: t.textFaint),
        ],
      ),
    );
  }
}

class _NightsPicker extends StatelessWidget {
  const _NightsPicker({required this.nights, required this.onChanged});

  final int nights;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      padding: Insets.panelWide,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STAYING',
                  style: context.texts.labelSmall!.eyebrow.copyWith(
                    color: t.textFaint,
                  ),
                ),
                Gap.vXs,
                Text(
                  nights == 1 ? '1 night' : '$nights nights',
                  style: context.texts.titleSmall,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: nights > 1 ? () => onChanged(nights - 1) : null,
            icon: const Icon(Icons.remove_rounded),
            tooltip: 'One night fewer',
          ),
          IconButton(
            onPressed: nights < 30 ? () => onChanged(nights + 1) : null,
            icon: const Icon(Icons.add_rounded),
            tooltip: 'One night more',
          ),
        ],
      ),
    );
  }
}

class _ChecklistPreview extends StatelessWidget {
  const _ChecklistPreview({required this.festival});

  final Festival festival;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      elevated: false,
      fill: t.surfaceSunken,
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR CHECKLIST WILL START WITH',
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: t.textFaint,
            ),
          ),
          Gap.vMd,
          for (final item in defaultChecklist(festival))
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_box_outline_blank_rounded,
                    size: 18,
                    color: t.textFaint,
                  ),
                  Gap.hSm,
                  Expanded(
                    child: Text(item, style: context.texts.bodySmall),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FestivalPicker extends StatelessWidget {
  const _FestivalPicker({required this.festivals});

  final List<Festival> festivals;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Gap.lg),
            child: Text('Which festival?', style: context.texts.titleMedium),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              itemCount: festivals.length,
              itemBuilder: (context, index) {
                final festival = festivals[index];
                return ListTile(
                  title: Text(festival.name),
                  subtitle: Text(
                    '${festival.place} · ${monthsLabel(festival.months)}',
                    style: context.texts.bodySmall!.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop(festival),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
