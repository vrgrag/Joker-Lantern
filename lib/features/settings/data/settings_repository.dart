import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';

/// Reads and writes [AppSettings] to the platform's key-value store.
///
/// Preferences are small and read once at start-up, so there is no cache layer
/// here beyond what SharedPreferences already does.
class SettingsRepository {
  const SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static Future<SettingsRepository> open() async =>
      SettingsRepository(await SharedPreferences.getInstance());

  static const _theme = 'settings.themeMode';
  static const _scale = 'settings.textScale';
  static const _motion = 'settings.reduceMotion';
  static const _sound = 'settings.soundEnabled';
  static const _reminder = 'settings.reminderEnabled';
  static const _hour = 'settings.reminderHour';
  static const _minute = 'settings.reminderMinute';
  static const _name = 'settings.displayName';
  static const _avatar = 'settings.avatarPath';

  AppSettings read() {
    const fallback = AppSettings();
    return AppSettings(
      themeMode: _readTheme(),
      textScale: (_prefs.getDouble(_scale) ?? fallback.textScale).clamp(
        AppSettings.minTextScale,
        AppSettings.maxTextScale,
      ),
      reduceMotion: _prefs.getBool(_motion) ?? fallback.reduceMotion,
      soundEnabled: _prefs.getBool(_sound) ?? fallback.soundEnabled,
      reminderEnabled: _prefs.getBool(_reminder) ?? fallback.reminderEnabled,
      reminderHour: _prefs.getInt(_hour) ?? fallback.reminderHour,
      reminderMinute: _prefs.getInt(_minute) ?? fallback.reminderMinute,
      displayName: _prefs.getString(_name) ?? fallback.displayName,
      avatarPath: _prefs.getString(_avatar),
    );
  }

  ThemeMode _readTheme() {
    final stored = _prefs.getString(_theme);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == stored,
      orElse: () => ThemeMode.dark,
    );
  }

  Future<void> write(AppSettings settings) async {
    await Future.wait([
      _prefs.setString(_theme, settings.themeMode.name),
      _prefs.setDouble(_scale, settings.textScale),
      _prefs.setBool(_motion, settings.reduceMotion),
      _prefs.setBool(_sound, settings.soundEnabled),
      _prefs.setBool(_reminder, settings.reminderEnabled),
      _prefs.setInt(_hour, settings.reminderHour),
      _prefs.setInt(_minute, settings.reminderMinute),
      _prefs.setString(_name, settings.displayName),
      if (settings.avatarPath case final path?)
        _prefs.setString(_avatar, path)
      else
        _prefs.remove(_avatar),
    ]);
  }

  Future<void> clear() async {
    for (final key in [
      _theme,
      _scale,
      _motion,
      _sound,
      _reminder,
      _hour,
      _minute,
      _name,
      _avatar,
    ]) {
      await _prefs.remove(key);
    }
  }
}
