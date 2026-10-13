import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/reminders/data/models/reminder_model.dart';
import 'package:mo7spa/features/reminders/data/reminder_schedule.dart';

/// Labels, icons and colors for reminder kinds and repeats.
extension ReminderKindUi on ReminderKind {
  String get label => switch (this) {
    ReminderKind.bill => 'فاتورة',
    ReminderKind.birthday => 'عيد ميلاد',
    ReminderKind.general => 'تذكير',
  };

  String get pluralLabel => switch (this) {
    ReminderKind.bill => 'فواتير',
    ReminderKind.birthday => 'أعياد ميلاد',
    ReminderKind.general => 'عامة',
  };

  IconData get icon => switch (this) {
    ReminderKind.bill => Icons.receipt_long_rounded,
    ReminderKind.birthday => Icons.cake_rounded,
    ReminderKind.general => Icons.notifications_active_rounded,
  };

  Color get color => switch (this) {
    ReminderKind.bill => appColors.warning,
    ReminderKind.birthday => appColors.pink,
    ReminderKind.general => appColors.blue,
  };

  /// Verb on the "done" button.
  String get doneLabel => switch (this) {
    ReminderKind.bill => 'اتدفعت',
    ReminderKind.birthday => 'اتعمل',
    ReminderKind.general => 'اتعمل',
  };

  String get lastDonePrefix => switch (this) {
    ReminderKind.bill => 'آخر دفع',
    ReminderKind.birthday => 'آخر مرة',
    ReminderKind.general => 'آخر مرة',
  };

  List<String> get titleSuggestions => switch (this) {
    ReminderKind.bill => const [
      'فاتورة الكهربا',
      'فاتورة الميه',
      'فاتورة الغاز',
      'النت',
      'كارت الموبايل',
      'الإيجار',
      'الاشتراك',
    ],
    ReminderKind.birthday => const ['عيد ميلاد'],
    ReminderKind.general => const [
      'الدوا',
      'كشف الدكتور',
      'زيارة',
      'تجديد البطاقة',
      'تغيير زيت العربية',
    ],
  };
}

extension ReminderRepeatUi on ReminderRepeat {
  String get label => switch (this) {
    ReminderRepeat.once => 'مرة واحدة',
    ReminderRepeat.daily => 'يومي',
    ReminderRepeat.weekly => 'أسبوعي',
    ReminderRepeat.monthly => 'شهري',
    ReminderRepeat.yearly => 'سنوي',
  };
}

class ReminderText {
  ReminderText._();

  static String date(DateTime d) => DateFormat('d MMMM', 'ar_EG').format(d);

  static String dateWithYear(DateTime d) =>
      DateFormat('d MMMM y', 'ar_EG').format(d);

  static String time(int minutes) {
    final t = DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60);
    return DateFormat('h:mm a', 'ar_EG').format(t);
  }

  static String _days(int n) {
    if (n == 1) return 'يوم';
    if (n == 2) return 'يومين';
    if (n <= 10) return '$n أيام';
    return '$n يوم';
  }

  /// "النهارده" / "بكرة" / "بعد 3 أيام" / "متأخر يومين" / "اتعمل".
  static String due(ReminderModel r, DateTime now) {
    if (!r.isActive) return 'خلص';
    final days = ReminderSchedule.daysUntil(r, now);
    if (days == 0) return 'النهارده';
    if (days == 1) return 'بكرة';
    if (days == -1) return 'متأخر من امبارح';
    if (days < 0) return 'متأخر ${_days(-days)}';
    if (days <= 14) return 'بعد ${_days(days)}';
    return date(r.effectiveDate);
  }

  static Color dueColor(ReminderModel r, DateTime now) {
    switch (ReminderSchedule.status(r, now)) {
      case ReminderStatus.overdue:
        return appColors.error;
      case ReminderStatus.today:
        return appColors.warning;
      case ReminderStatus.thisWeek:
        return appColors.primary;
      case ReminderStatus.later:
      case ReminderStatus.inactive:
        return appColors.textSecondary;
    }
  }

  static String sinceDone(DateTime d, DateTime now) {
    final days = ReminderSchedule.dateOnly(
      now,
    ).difference(ReminderSchedule.dateOnly(d)).inDays;
    if (days == 0) return 'النهارده';
    if (days == 1) return 'امبارح';
    return '${date(d)} (من ${_days(days)})';
  }
}
