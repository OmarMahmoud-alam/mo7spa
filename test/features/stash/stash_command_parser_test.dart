import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/stash/data/stash_command_parser.dart';

void main() {
  const parser = StashCommandParser();

  void expectStore(String input, String item, String location) {
    final r = parser.parse(input);
    expect(r, isA<StoreIntent>(), reason: input);
    r as StoreIntent;
    expect(r.item, item, reason: input);
    expect(r.location, location, reason: input);
  }

  void expectFind(String input, String query) {
    final r = parser.parse(input);
    expect(r, isA<FindIntent>(), reason: input);
    expect((r as FindIntent).query, query, reason: input);
  }

  group('store', () {
    test('basic verbs', () {
      expectStore('انا مخزن تابلت في الدولاب', 'تابلت', 'في الدولاب');
      expectStore('خزنت التابلت في الدولاب', 'التابلت', 'في الدولاب');
      expectStore('حطيت المفاتيح جوه الدرج', 'المفاتيح', 'جوه الدرج');
      expectStore('شلت الباسبور تحت المرتبة', 'الباسبور', 'تحت المرتبة');
      expectStore(
        'أنا حاطط شنطة السفر فوق الدولاب اللي في الأوضة',
        'شنطة السفر',
        'فوق الدولاب اللي في الأوضة',
      );
    });

    test('item before the verb and no verb', () {
      expectStore('التابلت حطيته في الدرج', 'التابلت', 'في الدرج');
      expectStore('الشاحن في شنطة اللاب', 'الشاحن', 'في شنطة اللاب');
    });

    test('Egyptian short preposition', () {
      expectStore('سبت الساعة ف العربية', 'الساعة', 'ف العربية');
    });

    test('drops possessive filler', () {
      expectStore('حطيت الشاحن بتاعي على المكتب', 'الشاحن', 'على المكتب');
    });
  });

  group('find', () {
    test('question forms', () {
      expectFind('فين التابلت', 'التابلت');
      expectFind('التابلت فين؟', 'التابلت');
      expectFind('بدور على التابلت', 'التابلت');
      expectFind('بدور علي الشاحن', 'الشاحن');
      expectFind('انا حطيت المفتاح فين', 'المفتاح');
      expectFind('مكان الباسبور', 'الباسبور');
    });
  });

  group('list and remove', () {
    test('what is in a place', () {
      final r = parser.parse('ايه اللي في الدولاب');
      expect(r, isA<ListLocationIntent>());
      expect((r as ListLocationIntent).location, 'في الدولاب');

      final r2 = parser.parse('الدولاب فيه ايه');
      expect(r2, isA<ListLocationIntent>());
      expect((r2 as ListLocationIntent).location, 'الدولاب');
    });

    test('all items', () {
      expect(parser.parse('كل حاجاتي'), isA<ListAllIntent>());
    });

    test('took it out', () {
      final r = parser.parse('خدت الشاحن من الشنطة');
      expect(r, isA<RemoveIntent>());
      expect((r as RemoveIntent).item, 'الشاحن');

      final r2 = parser.parse('شلت التابلت من الدولاب');
      expect(r2, isA<RemoveIntent>());
      expect((r2 as RemoveIntent).item, 'التابلت');

      expect(parser.parse('امسح التابلت'), isA<RemoveIntent>());
    });

    test('unknown', () {
      expect(parser.parse('ازيك'), isA<UnknownIntent>());
      expect(parser.parse(''), isA<UnknownIntent>());
    });
  });
}
