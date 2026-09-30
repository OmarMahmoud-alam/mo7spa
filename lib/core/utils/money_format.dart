import 'package:intl/intl.dart';

/// Shared money formatters (English digits, comma grouping).
abstract final class MoneyFormat {
  static final _decimal = NumberFormat('#,##0.00', 'en');
  static final _whole = NumberFormat('#,##0', 'en');

  /// e.g. 1,234.50
  static String decimal(num v) => _decimal.format(v);

  /// e.g. 1,235
  static String whole(num v) => _whole.format(v);
}
