import 'package:mo7spa/features/vault/data/models/vault_entry.dart';

/// Default (empty) fields offered when creating an entry of each type.
abstract final class VaultTemplates {
  static List<VaultField> fieldsFor(VaultEntryType type) => switch (type) {
    VaultEntryType.password => const [
      VaultField(label: 'الموقع/التطبيق'),
      VaultField(label: 'الرابط'),
      VaultField(label: 'اسم المستخدم/الإيميل'),
      VaultField(label: 'الباسورد', secret: true),
      VaultField(label: 'التحقق بخطوتين مربوط بـ'),
    ],
    VaultEntryType.wifi => const [
      VaultField(label: 'اسم الشبكة'),
      VaultField(label: 'الباسورد', secret: true),
    ],
    VaultEntryType.security => const [
      VaultField(label: 'السؤال 1'),
      VaultField(label: 'الإجابة 1', secret: true),
      VaultField(label: 'السؤال 2'),
      VaultField(label: 'الإجابة 2', secret: true),
      VaultField(label: 'السؤال 3'),
      VaultField(label: 'الإجابة 3', secret: true),
      VaultField(label: 'أكواد الطوارئ', secret: true),
    ],
    VaultEntryType.transfer => const [
      VaultField(label: 'النوع (IBAN/InstaPay/محفظة)'),
      VaultField(label: 'البنك'),
      VaultField(label: 'الرقم/العنوان'),
      VaultField(label: 'PIN التطبيق', secret: true),
    ],
    VaultEntryType.card => const [
      VaultField(label: 'البنك'),
      VaultField(label: 'اسم صاحب الكارت'),
      VaultField(label: 'رقم الكارت', secret: true),
      VaultField(label: 'تاريخ الانتهاء'),
      VaultField(label: 'CVV', secret: true),
      VaultField(label: 'PIN', secret: true),
    ],
    VaultEntryType.document => const [
      VaultField(label: 'نوع الوثيقة'),
      VaultField(label: 'الرقم', secret: true),
      VaultField(label: 'تاريخ الإصدار'),
      VaultField(label: 'تاريخ الانتهاء'),
    ],
    VaultEntryType.pin => const [
      VaultField(label: 'لإيه'),
      VaultField(label: 'الكود', secret: true),
    ],
    VaultEntryType.general => const [],
  };
}
