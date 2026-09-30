import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/utils/money_format.dart';

void main() {
  const values = <num>[0, 1234.5, -99.99, 1e7];

  test('decimal matches NumberFormat #,##0.00', () {
    final f = NumberFormat('#,##0.00', 'en');
    for (final v in values) {
      expect(MoneyFormat.decimal(v), f.format(v));
    }
    expect(MoneyFormat.decimal(1234.5), '1,234.50');
  });

  test('whole matches NumberFormat #,##0', () {
    final f = NumberFormat('#,##0', 'en');
    for (final v in values) {
      expect(MoneyFormat.whole(v), f.format(v));
    }
    expect(MoneyFormat.whole(1e7), '10,000,000');
  });
}
