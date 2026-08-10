import 'package:flutter/material.dart';

/// Everything the user can change about how the app behaves.
///
/// Kept as one immutable value so a change is a single write and the UI has a
/// single thing to watch.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.textScale = 1,
    this.reduceMotion = false,
    this.soundEnabled = true,
    this.reminderEnabled = false,
    this.reminderHour = 20,
    this.reminderMinute = 0,
    this.displayName = '',
    this.avatarPath,
  });

  final ThemeMode themeMode;

  /// Multiplies the system text scale rather than replacing it, so a user who
  /// has already enlarged text system-wide is not shrunk back down.
  final double textScale;

  final bool reduceMotion;

  /// Whether the soft interface sounds play. On by default, off in one tap.
  final bool soundEnabled;

  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  final String displayName;

  /// Absolute path inside the app's documents directory. Null until the user
  /// chooses a picture.
  final String? avatarPath;

  static const minTextScale = 0.85;
  static const maxTextScale = 1.4;

  TimeOfDay get reminderTime =>
      TimeOfDay(hour: reminderHour, minute: reminderMinute);

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? textScale,
    bool? reduceMotion,
    bool? soundEnabled,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    String? displayName,
    String? avatarPath,
    bool clearAvatar = false,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    textScale: textScale ?? this.textScale,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    displayName: displayName ?? this.displayName,
    avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.textScale == textScale &&
      other.reduceMotion == reduceMotion &&
      other.soundEnabled == soundEnabled &&
      other.reminderEnabled == reminderEnabled &&
      other.reminderHour == reminderHour &&
      other.reminderMinute == reminderMinute &&
      other.displayName == displayName &&
      other.avatarPath == avatarPath;

  @override
  int get hashCode => Object.hash(
    themeMode,
    textScale,
    reduceMotion,
    soundEnabled,
    reminderEnabled,
    reminderHour,
    reminderMinute,
    displayName,
    avatarPath,
  );
}
