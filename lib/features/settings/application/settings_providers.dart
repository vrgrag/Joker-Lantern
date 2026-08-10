import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// The user's preferences, loaded during start-up and written on every change.
///
/// Defaults are returned before [SettingsController.load] runs so nothing has
/// to handle a "settings not ready" state; start-up simply replaces them with
/// the stored values before the first screen is built.
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  SettingsRepository? _repository;

  @override
  AppSettings build() => const AppSettings();

  Future<void> load() async {
    _repository = await SettingsRepository.open();
    state = _repository!.read();
  }

  Future<void> _update(AppSettings next) async {
    state = next;
    await _repository?.write(next);
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> setTextScale(double scale) => _update(
    state.copyWith(
      textScale: scale.clamp(
        AppSettings.minTextScale,
        AppSettings.maxTextScale,
      ),
    ),
  );

  Future<void> setReduceMotion(bool value) =>
      _update(state.copyWith(reduceMotion: value));

  Future<void> setSoundEnabled(bool value) =>
      _update(state.copyWith(soundEnabled: value));

  Future<void> setReminder({required bool enabled, TimeOfDay? at}) => _update(
    state.copyWith(
      reminderEnabled: enabled,
      reminderHour: at?.hour,
      reminderMinute: at?.minute,
    ),
  );

  Future<void> setDisplayName(String name) =>
      _update(state.copyWith(displayName: name.trim()));

  Future<void> setAvatarPath(String? path) => _update(
    path == null
        ? state.copyWith(clearAvatar: true)
        : state.copyWith(avatarPath: path),
  );

  Future<void> resetToDefaults() async {
    await _repository?.clear();
    state = const AppSettings();
  }
}
