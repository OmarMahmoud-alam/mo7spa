import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mo7spa/features/goals/data/goal_money.dart';
import 'package:mo7spa/features/goals/data/goal_notification_plan.dart';
import 'package:mo7spa/features/goals/data/models/goal_model.dart';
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

  /// Set when a goal notification is tapped (goal id); the shell opens the
  /// goal page. Cleared by the listener.
  static final ValueNotifier<String?> goalOpened = ValueNotifier(null);

  /// Called for the "عملتها ✅" action button (goal id). Must be set before
  /// [init] so a cold start from the action is not lost.
  static Future<void> Function(String goalId)? onGoalDone;

  static const goalDoneAction = 'goal_done';
  static const _goalCategory = 'goal_actions';
  static const _goalPayload = 'goal:';

  static const _goalDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'goals',
      'أهدافي',
      channelDescription: 'تنبيهات العادات والأهداف',
      importance: Importance.high,
      priority: Priority.high,
      actions: [
        AndroidNotificationAction(
          goalDoneAction,
          'عملتها ✅',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    ),
    iOS: DarwinNotificationDetails(categoryIdentifier: _goalCategory),
  );

  static const budgetPayload = 'budget';

  static const _budgetDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'budgets',
      'الميزانيات',
      channelDescription: 'تنبيهات الميزانية الشهرية',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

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
        settings: InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
            notificationCategories: [
              DarwinNotificationCategory(
                _goalCategory,
                actions: [
                  DarwinNotificationAction.plain(
                    goalDoneAction,
                    'عملتها ✅',
                    options: {DarwinNotificationActionOption.foreground},
                  ),
                ],
              ),
            ],
          ),
        ),
        onDidReceiveNotificationResponse: handleResponse,
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        final response = launch!.notificationResponse;
        if (response != null) {
          handleResponse(response);
        } else {
          tapped.value++;
        }
      }
      _ready = true;
    } catch (e) {
      log('Notification init failed: $e');
    }
  }

  /// Routes a tap or action: goal payloads go to the goal handlers, anything
  /// else opens the reminders tab.
  @visibleForTesting
  static void handleResponse(NotificationResponse r) {
    final payload = r.payload;
    // Budget alerts only bring the app to the front.
    if (payload == budgetPayload) return;
    if (payload != null && payload.startsWith(_goalPayload)) {
      final id = payload.substring(_goalPayload.length);
      if (r.actionId == goalDoneAction) {
        onGoalDone?.call(id);
      } else {
        goalOpened.value = id;
      }
      return;
    }
    tapped.value++;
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
    // Cancel reminder notifications only: goal ones use negative ids.
    try {
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.id >= 0) await _plugin.cancel(id: p.id);
      }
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

  // --- Goals ----------------------------------------------------------------
  // Goal notification ids are negative so they never collide with reminders:
  // id = -(hash * 64 + slot) - 1.

  static int _goalBase(String goalId) {
    var h = 0x811c9dc5;
    for (final c in goalId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return (h & 0xfffff) * 64;
  }

  static int goalNotificationId(String goalId, int slot) =>
      -(_goalBase(goalId) + slot) - 1;

  Future<void> cancelGoal(String goalId) async {
    if (!_ready) return;
    try {
      for (var slot = 0; slot < GoalNotificationPlan.days * 2; slot++) {
        await _plugin.cancel(id: goalNotificationId(goalId, slot));
      }
    } catch (e) {
      log('Goal notification cancel failed: $e');
    }
  }

  Future<void> scheduleGoal(
    GoalModel g, [
    DateTime? now,
    GoalAutoResult? auto,
  ]) async {
    if (!_ready) return;
    await cancelGoal(g.id);
    for (final n in GoalNotificationPlan.build(
      g,
      now ?? DateTime.now(),
      auto: auto,
    )) {
      try {
        await _plugin.zonedSchedule(
          id: goalNotificationId(g.id, n.slot),
          scheduledDate: tz.TZDateTime.from(n.at, tz.local),
          notificationDetails: _goalDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: '$_goalPayload${g.id}',
        );
      } catch (e) {
        log('Goal notification schedule failed: $e');
      }
    }
  }

  /// Re-plans every goal (startup, restore from backup).
  Future<void> rescheduleAllGoals(
    List<GoalModel> goals, {
    GoalAutoResult? Function(GoalModel)? autoOf,
  }) async {
    if (!_ready) return;
    try {
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.id < 0) await _plugin.cancel(id: p.id);
      }
    } catch (_) {}
    for (final g in goals) {
      await scheduleGoal(g, null, autoOf?.call(g));
    }
  }

  // --- Budgets --------------------------------------------------------------
  // Budget alerts are shown right away and use ids far below the goal range
  // (goals stay above about -67 million, reminders are non-negative):
  // id = -2,000,000,000 - hash16 * 2 - (threshold == 100 ? 1 : 0).

  static int budgetNotificationId(String categoryId, int threshold) {
    var h = 0x811c9dc5;
    for (final c in categoryId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return -2000000000 - (h & 0xffff) * 2 - (threshold >= 100 ? 1 : 0);
  }

  Future<void> showBudgetAlert({
    required String categoryId,
    required int threshold,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: budgetNotificationId(categoryId, threshold),
        title: title,
        body: body,
        notificationDetails: _budgetDetails,
        payload: budgetPayload,
      );
    } catch (e) {
      log('Budget notification failed: $e');
    }
  }
}
