import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/audio/sound_service.dart';
import '../../../core/notifications/reminder_service.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/lantern_theme.dart';
import '../../../core/widgets/gilded_panel.dart';
import '../../../core/widgets/stage_background.dart';
import '../../legal/presentation/legal_screen.dart';
import '../application/settings_providers.dart';
import '../data/data_exporter.dart';
import '../domain/app_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const path = '/profile/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back',
                      style: IconButton.styleFrom(
                        foregroundColor: t.textSecondary,
                      ),
                    ),
                    Gap.hSm,
                    Text('Settings', style: context.texts.titleLarge),
                  ],
                ),
              ),
              const Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.xxxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Appearance(),
                      Gap.vLg,
                      _Reminders(),
                      Gap.vLg,
                      _YourData(),
                      Gap.vLg,
                      _About(),
                    ],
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

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: Gap.sm, bottom: Gap.sm),
          child: Text(
            title.toUpperCase(),
            style: context.texts.labelSmall!.eyebrow.copyWith(
              color: context.lantern.accent,
            ),
          ),
        ),
        GildedPanel(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.lg,
            vertical: Gap.sm,
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _Appearance extends ConsumerWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    return _Group(
      title: 'Appearance',
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Theme', style: context.texts.bodyMedium),
              Gap.vSm,
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.dark, label: Text('Night')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Day')),
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (value) =>
                    controller.setThemeMode(value.first),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Text size', style: context.texts.bodyMedium),
                  ),
                  Text(
                    '${(settings.textScale * 100).round()}%',
                    style: context.texts.labelMedium!.tabular.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ),
              Slider(
                value: settings.textScale,
                min: AppSettings.minTextScale,
                max: AppSettings.maxTextScale,
                divisions: 11,
                onChanged: controller.setTextScale,
              ),
              Text(
                'Applied on top of your device setting, so the two add up '
                'rather than fight.',
                style: context.texts.bodySmall!.copyWith(color: t.textFaint),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        SwitchListTile(
          value: settings.reduceMotion,
          onChanged: controller.setReduceMotion,
          contentPadding: EdgeInsets.zero,
          title: Text('Reduce motion', style: context.texts.bodyMedium),
          subtitle: Text(
            'Turns off the drifting light and the card animations.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ),
        const Divider(height: 1),
        SwitchListTile(
          value: settings.soundEnabled,
          onChanged: (value) async {
            await controller.setSoundEnabled(value);
            // Play the tap once when turning it on, so the choice is audible.
            if (value) ref.read(soundServiceProvider).click();
          },
          contentPadding: EdgeInsets.zero,
          title: Text('Sound effects', style: context.texts.bodyMedium),
          subtitle: Text(
            'A soft tap on buttons and a chime when a card is revealed.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ),
      ],
    );
  }
}

class _Reminders extends ConsumerWidget {
  const _Reminders();

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final controller = ref.read(settingsProvider.notifier);
    final reminders = ref.read(reminderServiceProvider);

    if (!enabled) {
      await reminders.cancel();
      await controller.setReminder(enabled: false);
      return;
    }

    final granted = await reminders.requestPermission();
    if (!granted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications are off for this app in your device settings.',
            ),
          ),
        );
      }
      return;
    }

    final time = ref.read(settingsProvider).reminderTime;
    await reminders.scheduleDaily(time);
    await controller.setReminder(enabled: true, at: time);
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: settings.reminderTime,
      helpText: 'Remind me at',
    );
    if (picked == null) return;

    await ref.read(settingsProvider.notifier).setReminder(
      enabled: settings.reminderEnabled,
      at: picked,
    );
    if (settings.reminderEnabled) {
      await ref.read(reminderServiceProvider).scheduleDaily(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;
    final settings = ref.watch(settingsProvider);

    return _Group(
      title: 'Reminders',
      children: [
        SwitchListTile(
          value: settings.reminderEnabled,
          onChanged: (value) => _toggle(context, ref, value),
          contentPadding: EdgeInsets.zero,
          title: Text('Daily review reminder', style: context.texts.bodyMedium),
          subtitle: Text(
            'One notification a day, from your phone. Nothing is sent '
            'anywhere.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => _pickTime(context, ref),
          title: Text('Time', style: context.texts.bodyMedium),
          trailing: Text(
            settings.reminderTime.format(context),
            style: context.texts.bodyMedium!.tabular.copyWith(color: t.accent),
          ),
        ),
      ],
    );
  }
}

class _YourData extends ConsumerWidget {
  const _YourData();

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final file = await ref.read(dataExporterProvider).writeToTemporaryFile();
    if (!context.mounted) return;

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Joker Lantern export',
      ),
    );
  }

  Future<void> _erase(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase everything?'),
        content: const Text(
          'Saved festivals, trips, checklists and every card you have learned '
          'will be deleted from this device. The guide itself stays. This '
          'cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(dataExporterProvider).eraseEverything();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your data has been erased.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return _Group(
      title: 'Your data',
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => _export(context, ref),
          leading: Icon(Icons.ios_share_rounded, color: t.textSecondary),
          title: Text('Export as JSON', style: context.texts.bodyMedium),
          subtitle: Text(
            'Trips, saved festivals and study history in a readable file.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => _erase(context, ref),
          leading: Icon(Icons.delete_outline_rounded, color: t.danger),
          title: Text(
            'Erase everything',
            style: context.texts.bodyMedium!.copyWith(color: t.danger),
          ),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return _Group(
      title: 'About',
      children: [
        for (final document in LegalDocument.values) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => context.push(LegalScreen.pathFor(document)),
            title: Text(document.title, style: context.texts.bodyMedium),
            trailing: Icon(Icons.chevron_right_rounded, color: t.textFaint),
          ),
          const Divider(height: 1),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.lg),
          child: Text(
            'Joker Lantern 1.0.0 · Works entirely offline. No account, no '
            'tracking, no advertising.',
            style: context.texts.bodySmall!.copyWith(color: t.textFaint),
          ),
        ),
      ],
    );
  }
}
