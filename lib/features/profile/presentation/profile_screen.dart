import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/lantern_mark.dart';
import '../../../core/widgets/section_scaffold.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/presentation/festival_screen.dart';
import '../../learn/application/learn_providers.dart';
import '../../learn/data/study_repository.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../trips/application/trips_providers.dart';
import '../data/avatar_store.dart';
import 'avatar_crop_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(studyStatsProvider).valueOrNull ?? StudyStats.empty;
    final saved = ref.watch(savedFestivalsProvider);
    final trips = ref.watch(tripPlansProvider);
    final totalCards = ref.watch(allCardsProvider).length;

    return SectionScaffold(
      eyebrow: 'What you have collected',
      title: 'You',
      lanternCluster: true,
      actions: [
        IconButton.filledTonal(
          onPressed: () => context.push(SettingsScreen.path),
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
        ),
      ],
      slivers: [
        SliverPadding(
          padding: Insets.page,
          sliver: SliverList.list(
            children: [
              const _Identity(),
              Gap.vLg,
              _Numbers(
                stats: stats,
                totalCards: totalCards,
                savedCount: saved.length,
                tripCount: trips.length,
              ),
              Gap.vLg,
              const _SavedShelf(),
            ],
          ),
        ),
      ],
    );
  }
}

/// Distinguishes "remove the picture" from "the sheet was dismissed", which a
/// nullable [ImageSource] alone cannot.
enum _PictureAction { camera, gallery, remove }

class _Identity extends ConsumerWidget {
  const _Identity();

  Future<void> _changePicture(BuildContext context, WidgetRef ref) async {
    final store = ref.read(avatarStoreProvider);
    final settings = ref.read(settingsProvider.notifier);
    final current = ref.read(settingsProvider).avatarPath;

    final action = await showModalBottomSheet<_PictureAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(_PictureAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from library'),
              onTap: () => Navigator.of(context).pop(_PictureAction.gallery),
            ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remove picture'),
                onTap: () => Navigator.of(context).pop(_PictureAction.remove),
              ),
          ],
        ),
      ),
    );

    if (action == null) return;

    if (action == _PictureAction.remove) {
      await store.remove(current);
      await settings.setAvatarPath(null);
      return;
    }

    final source = action == _PictureAction.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    final Uint8List? picked;
    try {
      picked = await store.pick(source);
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'That picture could not be opened. Permission may be off in '
              'your device settings.',
            ),
          ),
        );
      }
      return;
    }

    if (picked == null || !context.mounted) return;

    final cropped = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => AvatarCropScreen(image: picked!)),
    );
    if (cropped == null) return;

    final path = await store.save(cropped, replacing: current);
    await settings.setAvatarPath(path);
  }

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(
      text: ref.read(settingsProvider).displayName,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What should we call you?'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Your name'),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (name != null) {
      await ref.read(settingsProvider.notifier).setDisplayName(name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final settings = ref.watch(settingsProvider);
    final streak = ref.watch(studyStatsProvider).valueOrNull?.streakDays ?? 0;

    return GildedPanel(
      padding: Insets.panelWide,
      glow: 0.4,
      child: Row(
        children: [
          _Avatar(
            path: settings.avatarPath,
            onTap: () => _changePicture(context, ref),
          ),
          Gap.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _editName(context, ref),
                  child: Text(
                    settings.displayName.isEmpty
                        ? 'Add your name'
                        : settings.displayName,
                    style: context.texts.headlineSmall!.copyWith(
                      color: settings.displayName.isEmpty
                          ? t.textFaint
                          : t.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Gap.vXs,
                Text(
                  streak == 0
                      ? 'No streak yet — review once to start one'
                      : '$streak ${streak == 1 ? 'day' : 'days'} in a row',
                  style: context.texts.bodySmall!.copyWith(
                    color: streak == 0 ? t.textSecondary : t.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path, required this.onTap});

  final String? path;
  final VoidCallback onTap;

  static const _size = 84.0;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Semantics(
      button: true,
      label: path == null ? 'Add a profile picture' : 'Change your picture',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.surfaceSunken,
            border: Border.all(color: t.accent.withValues(alpha: 0.5)),
          ),
          clipBehavior: Clip.antiAlias,
          child: path == null
              ? const Padding(
                  padding: EdgeInsets.all(Gap.md),
                  child: LanternMark(size: 52, animate: false),
                )
              : Image.file(
                  File(path!),
                  fit: BoxFit.cover,
                  // The file can vanish if the user clears storage from the
                  // system settings, and a missing avatar should not be a red
                  // error box in the middle of the screen.
                  errorBuilder: (context, _, _) => Icon(
                    Icons.person_outline_rounded,
                    color: t.textFaint,
                  ),
                ),
        ),
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({
    required this.stats,
    required this.totalCards,
    required this.savedCount,
    required this.tripCount,
  });

  final StudyStats stats;
  final int totalCards;
  final int savedCount;
  final int tripCount;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return GildedPanel(
      padding: Insets.panelWide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE NUMBERS',
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: t.textFaint,
            ),
          ),
          Gap.vLg,
          Wrap(
            spacing: Gap.xl,
            runSpacing: Gap.lg,
            children: [
              _Figure(value: '$savedCount', label: 'festivals saved'),
              _Figure(value: '$tripCount', label: 'trips planned'),
              _Figure(
                value: '${stats.cardsKnown}',
                label: 'cards known of $totalCards',
              ),
              _Figure(
                value: '${stats.cardsStarted}',
                label: 'cards started',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return SizedBox(
      width: 132,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: context.texts.headlineMedium!.tabular.copyWith(
              color: t.accent,
            ),
          ),
          Gap.vXs,
          Text(
            label,
            style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SavedShelf extends ConsumerWidget {
  const _SavedShelf();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final saved = ref.watch(savedFestivalsProvider);

    return GildedPanel(
      padding: Insets.panelWide,
      elevated: false,
      fill: t.surfaceSunken,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SAVED',
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: t.textFaint,
            ),
          ),
          Gap.vMd,
          if (saved.isEmpty)
            Text(
              'Nothing saved yet. The bookmark on any festival page keeps it '
              'here and pushes its cards to the front of your learning queue.',
              style: context.texts.bodySmall!.copyWith(color: t.textSecondary),
            )
          else
            for (final festival in saved)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => context.push(FestivalScreen.pathFor(festival.id)),
                title: Text(festival.name, style: context.texts.bodyMedium),
                subtitle: Text(
                  festival.place,
                  style: context.texts.bodySmall!.copyWith(
                    color: t.textSecondary,
                  ),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: t.textFaint),
              ),
        ],
      ),
    );
  }
}
