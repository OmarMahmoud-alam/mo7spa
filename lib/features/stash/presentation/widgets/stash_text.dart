import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';

/// Phrasing helpers for stash replies.
class StashText {
  StashText._();

  static const _preps = {
    'في', 'ف', 'جوه', 'جوا', 'تحت', 'فوق', 'علي', 'ع', //
    'ورا', 'جنب', 'عند', 'بين', 'قدام', 'جمب', 'بجوار',
  };

  /// "الدولاب" → "في الدولاب"; keeps "تحت السرير" as is.
  static String where(String location) {
    final first = ArabicText.normalize(location.trim().split(' ').first);
    return _preps.contains(first) ? location.trim() : 'في ${location.trim()}';
  }

  static String ago(DateTime d, DateTime now) {
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days <= 0) return 'النهارده';
    if (days == 1) return 'امبارح';
    if (days == 2) return 'من يومين';
    if (days <= 10) return 'من $days أيام';
    if (days < 30) return 'من $days يوم';
    final months = days ~/ 30;
    if (months == 1) return 'من شهر';
    if (months == 2) return 'من شهرين';
    if (months < 12) return 'من $months شهور';
    return 'من أكتر من سنة';
  }

  static String line(StoredItemModel i) => '${i.name} ${where(i.location)}';
}
