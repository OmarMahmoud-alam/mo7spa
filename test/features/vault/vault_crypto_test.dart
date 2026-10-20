import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/data/password_strength.dart';
import 'package:mo7spa/features/vault/data/vault_crypto.dart';
import 'package:mo7spa/features/vault/data/vault_templates.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';

String _hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('Argon2id matches the RFC 9106 test vector', () async {
    // RFC 9106 section 5.3: password, salt, secret and AD are repeated bytes.
    final kdf = DartArgon2id(
      parallelism: 4,
      memory: 32,
      iterations: 3,
      hashLength: 32,
    );
    final full = await kdf.deriveKey(
      secretKey: SecretKey(List.filled(32, 1)),
      nonce: List.filled(16, 2),
      optionalSecret: List.filled(8, 3),
      associatedData: List.filled(12, 4),
    );
    expect(
      _hex(await full.extractBytes()),
      '0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659',
    );
  });

  test('AES-GCM round trip, wrong key and wrong AAD fail', () async {
    final key = VaultCrypto.randomBytes(32);
    final box = await VaultCrypto.encrypt([1, 2, 3], key, aad: [9]);
    expect(await VaultCrypto.decrypt(box, key, aad: [9]), [1, 2, 3]);
    await expectLater(
      VaultCrypto.decrypt(box, VaultCrypto.randomBytes(32), aad: [9]),
      throwsA(isA<VaultMacException>()),
    );
    await expectLater(
      VaultCrypto.decrypt(box, key, aad: [8]),
      throwsA(isA<VaultMacException>()),
    );
  });

  test('deriveKey is deterministic per salt and runs off-isolate', () async {
    final salt = Uint8List(16);
    final a = await VaultCrypto.deriveKey('pw', salt, KdfParams.test);
    final b = await VaultCrypto.deriveKey('pw', salt, KdfParams.test);
    final c = await VaultCrypto.deriveKey('pw2', salt, KdfParams.test);
    expect(a, b);
    expect(a, isNot(c));
    expect(a.length, 32);
  });

  group('password strength', () {
    test('only rejects passwords shorter than 6', () {
      for (final p in ['', 'abc', '12345', '  ab  ']) {
        expect(PasswordStrength.evaluate(p).isAcceptable, isFalse, reason: p);
      }
      for (final p in ['123456', 'ali@2003', 'password']) {
        expect(PasswordStrength.evaluate(p).isAcceptable, isTrue, reason: p);
      }
    });

    test('scores weak passwords low', () {
      for (final p in ['ali@2003', 'password', '12345678', 'aaaaaaaaaaaa']) {
        expect(PasswordStrength.evaluate(p).score, lessThan(3), reason: p);
      }
    });

    test('accepts long mixed passwords and passphrases', () {
      for (final p in [
        'k9#Vq2!xLm8@',
        'correct horse battery staple',
        'قهوة الصبح مع امي كل يوم',
      ]) {
        expect(PasswordStrength.evaluate(p).isAcceptable, isTrue, reason: p);
      }
    });

    test('score stays within 0..4 and has a hint', () {
      for (final p in ['', 'a', 'x' * 40, 'Tr0ub4dor&3-long-enough!']) {
        final r = PasswordStrength.evaluate(p);
        expect(r.score, inInclusiveRange(0, 4));
        expect(r.hint, isNotEmpty);
      }
    });
  });

  test('templates: secrets flagged, general empty', () {
    expect(VaultTemplates.fieldsFor(VaultEntryType.general), isEmpty);
    final card = VaultTemplates.fieldsFor(VaultEntryType.card);
    expect(card.where((f) => f.secret).map((f) => f.label), [
      'رقم الكارت',
      'CVV',
      'PIN',
    ]);
    for (final t in VaultEntryType.values) {
      expect(t.arabicLabel, isNotEmpty);
    }
  });
}
