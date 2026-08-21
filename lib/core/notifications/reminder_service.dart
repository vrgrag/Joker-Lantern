import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// The one notification this app sends: a daily nudge to review, at a time the
/// user picked, and only if they asked for it.
///
/// Nothing is scheduled without an explicit opt-in, and permission is not
/// requested until the moment the switch is turned on — asking on first launch
/// is the fastest way to get a permanent "no".
class ReminderService {
  ReminderService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _notificationId = 1;
  static const _channelId = 'daily_review';

  bool _initialised = false;

  Future<void> _ensureInitialised() async {
    if (_initialised) return;

    tz_data.initializeTimeZones();

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // Asked for separately when the user enables reminders.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );

    _initialised = true;
  }

  /// Returns whether the platform granted permission. A false here should turn
  /// the switch back off rather than pretend the reminder is set.
  Future<bool> requestPermission() async {
    await _ensureInitialised();

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }

    return false;
  }

  Future<void> scheduleDaily(TimeOfDay time) async {
    await _ensureInitialised();
    await cancel();

    await _plugin.zonedSchedule(
      id: _notificationId,
      title: _dailyTitle(),
      body: _dailyBody(),
      scheduledDate: _nextOccurrence(time),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Daily review',
          channelDescription: 'A reminder to review your cards.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Inexact on purpose: a reminder that arrives a few minutes late costs
      // nothing, while an exact alarm needs a permission Android grants
      // grudgingly and reviewers question.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static const _titles = [
    'A lantern unlit is a story untold.',
    'Rio, Venice, Diwali — five minutes keeps them close.',
    'The carnival won\'t wait. Your cards are ready.',
    'Pack your memory before you pack your bag.',
    'Every great journey starts with knowing where you\'re going.',
    'One review session. Countless festivals remembered.',
    'The world is full of light. Keep up with it.',
  ];

  static const _bodies = [
    'A short review now and the details stay with you long after you land.',
    'Cards due today. A few minutes is all it takes.',
    'Recall one fact easily and it comes back later — forget it and it returns in ten minutes.',
    'Your next trip will be better for this. Five cards, five minutes.',
    'Small sessions every day beat one long cram the night before.',
    'The festival guide is only as useful as what you remember from it.',
    'Ten new cards a day. Today\'s batch is waiting.',
  ];

  static String _dailyTitle() {
    final index = DateTime.now().weekday % _titles.length;
    return _titles[index];
  }

  static String _dailyBody() {
    final index = (DateTime.now().day + DateTime.now().month) % _bodies.length;
    return _bodies[index];
  }

  Future<void> cancel() async {
    await _ensureInitialised();
    await _plugin.cancel(id: _notificationId);
  }

  tz.TZDateTime _nextOccurrence(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => ReminderService(FlutterLocalNotificationsPlugin()),
);
