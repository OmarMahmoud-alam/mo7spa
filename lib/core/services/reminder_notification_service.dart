import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules one local notification per active reminder (plus one the day
/// before for birthdays). Every call is best-effort: a failure is logged and
/// never breaks the reminder itself.
class ReminderNotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Set when the user taps a reminder notification; the home shell listens
  /// to open the reminders tab.
  static final ValueNotifier<int> tapped = ValueNotifier(0);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'التذكيرات',
      channelDescription: 'تذكيرات الفواتير وأعياد الميلاد',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e) {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (_) => tapped.value++,
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) tapped.value++;
      _ready = true;
    } catch (e) {
      log('Notification init failed: $e');
    }
  }

  /// Asks for permission (Android 13+ / iOS). Called when the first reminder
  /// is saved rather than at startup.
  Future<void> requestPermission() async {
    if (!_ready) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true, badge: true);
    } catch (e) {
      log('Notification permission failed: $e');
    }
  }

  /// Stable 31-bit id from the reminder id (FNV-1a), even for the main
  /// notification, odd for the "day before" one.
  static int _baseId(String id) {
    var h = 0x811c9dc5;
    for (final c in id.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return (h & 0x3fffffff) * 2;
  }

  Future<void> cancel(String reminderId) async {
    if (!_ready) return;
    final base = _baseId(reminderId);
    try {
      await _plugin.cancel(id: base);
      await _plugin.cancel(id: base + 1);
    } catch (e) {
      log('Notification cancel failed: $e');
    }
  }

  Future<void> schedule(ReminderModel r, {String? personName}) async {
    if (!_ready) return;
    await cancel(r.id);
    final at = ReminderSchedule.notifyAt(r);
    if (at == null) return;

    final who = personName == null ? '' : ' • $personName';
    final title = '${_emoji(r.kind)} ${r.title}$who';
    final body = switch (r.kind) {
      ReminderKind.bill => 'النهارده ميعاد الدفع',
      ReminderKind.birthday => 'النهارده عيد الميلاد 🎉',
      ReminderKind.general => 'تذكير',
    };
    final base = _baseId(r.id);
    await _at(base, at, title, body, r.id);
    if (r.kind == ReminderKind.birthday) {
      await _at(
        base + 1,
        at.subtract(const Duration(days: 1)),
        title,
        'بكرة عيد الميلاد — متنساش',
        r.id,
      );
    }
  }

  Future<void> _at(
    int id,
    DateTime at,
    String title,
    String body,
    String payload,
  ) async {
    if (!at.isAfter(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e) {
      log('Notification schedule failed: $e');
    }
  }

  /// Re-creates all notifications (startup, restore from backup).
  Future<void> rescheduleAll(
    List<ReminderModel> reminders,
    String? Function(String? personId) nameOf,
  ) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    for (final r in reminders) {
      await schedule(r, personName: nameOf(r.personId));
    }
  }

  static String _emoji(ReminderKind kind) => switch (kind) {
    ReminderKind.bill => '🧾',
    ReminderKind.birthday => '🎂',
    ReminderKind.general => '🔔',
  };
}
