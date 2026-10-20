import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/vault_crypto.dart';
import 'package:mo7spa/features/vault/data/vault_exceptions.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';

void main() {
  late Directory dir;
  late VaultService vault;
  late DateTime clock;

  final t0 = DateTime(2026, 1, 1);
  VaultEntryHeader header([String title = 'جيميل شخصي']) => VaultEntryHeader(
    type: VaultEntryType.password,
    title: title,
    owner: 'ماما',
    createdAt: t0,
    updatedAt: t0,
  );
  const body = VaultEntryBody(
    fields: [
      VaultField(label: 'الباسورد', value: 'S3cret-Value-XYZ', secret: true),
    ],
    notes: 'ملاحظة سرية جداً',
  );
  const pw = 'correct horse battery staple';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('vault_test');
    Hive.init(dir.path);
    clock = DateTime(2026, 1, 1, 12);
    vault = VaultService(kdfParams: KdfParams.test, now: () => clock);
    await vault.init();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('round trip: setup, unlock, save, list, read body', () async {
    final recovery = await vault.setup(pw);
    expect(vault.isSetUp, isTrue);
    expect(
      RegExp(r'^([0-9A-Z]{4}-){7}[0-9A-Z]{4}$').hasMatch(recovery),
      isTrue,
    );

    final u = await vault.unlock(pw);
    final id = await vault.save(u, header: header(), body: body);
    final list = await vault.readList(u);
    expect(list.single.id, id);
    expect(list.single.header, header());
    expect(list.single.hasExtraLock, isFalse);
    expect(await vault.readBody(u, id), body);
  });

  test('wrong password throws and increments the counter', () async {
    await vault.setup(pw);
    await expectLater(
      vault.unlock('nope'),
      throwsA(isA<VaultWrongPasswordException>()),
    );
    await expectLater(
      vault.unlock('nope2'),
      throwsA(isA<VaultWrongPasswordException>()),
    );
    // Persisted: a fresh service sees failures but no lock yet.
    expect(vault.retryAfter, Duration.zero);
    await vault.unlock(pw); // still allowed, resets
  });

  test('back-off: 30s after 5 failures, doubling, reset on success', () async {
    await vault.setup(pw);
    for (var i = 0; i < 5; i++) {
      await expectLater(
        vault.unlock('x'),
        throwsA(isA<VaultWrongPasswordException>()),
      );
    }
    expect(vault.retryAfter, const Duration(seconds: 30));
    // Even the right password is refused while blocked.
    await expectLater(vault.unlock(pw), throwsA(isA<VaultLockedException>()));

    clock = clock.add(const Duration(seconds: 31));
    expect(vault.retryAfter, Duration.zero);
    await expectLater(
      vault.unlock('x'),
      throwsA(isA<VaultWrongPasswordException>()),
    );
    expect(vault.retryAfter, const Duration(seconds: 60));

    clock = clock.add(const Duration(seconds: 61));
    await vault.unlock(pw);
    expect(vault.retryAfter, Duration.zero);
    // Counter reset: four more failures do not block.
    for (var i = 0; i < 4; i++) {
      await expectLater(
        vault.unlock('x'),
        throwsA(isA<VaultWrongPasswordException>()),
      );
    }
    expect(vault.retryAfter, Duration.zero);
  });

  test('back-off is persisted and capped at one hour', () async {
    await vault.setup(pw);
    for (var i = 0; i < 20; i++) {
      clock = clock.add(const Duration(hours: 2));
      await expectLater(
        vault.unlock('x'),
        throwsA(isA<VaultWrongPasswordException>()),
      );
    }
    expect(vault.retryAfter, const Duration(hours: 1));
    final again = VaultService(kdfParams: KdfParams.test, now: () => clock);
    await again.init();
    expect(again.retryAfter, const Duration(hours: 1));
  });

  test('change password keeps data, rejects the old password', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    final id = await vault.save(u, header: header(), body: body);
    await vault.changePassword(u, 'a brand new long password');

    await expectLater(
      vault.unlock(pw),
      throwsA(isA<VaultWrongPasswordException>()),
    );
    final u2 = await vault.unlock('a brand new long password');
    expect(await vault.readBody(u2, id), body);
  });

  test(
    'recovery key unlocks (case/dash insensitive), wrong one fails',
    () async {
      final recovery = await vault.setup(pw);
      final id = await vault.save(
        await vault.unlock(pw),
        header: header(),
        body: body,
      );

      final sloppy = recovery.toLowerCase().replaceAll('-', ' ');
      final u = await vault.unlockWithRecovery(sloppy);
      expect(await vault.readBody(u, id), body);

      await vault.changePassword(u, 'recovered new password');
      await vault.unlock('recovered new password');

      await expectLater(
        vault.unlockWithRecovery('AAAA-AAAA-AAAA-AAAA-AAAA-AAAA-AAAA-AAAA'),
        throwsA(isA<VaultWrongRecoveryKeyException>()),
      );
    },
  );

  test('regenerating the recovery key invalidates the old one', () async {
    final old = await vault.setup(pw);
    final u = await vault.unlock(pw);
    final fresh = await vault.regenerateRecoveryKey(u);
    expect(fresh, isNot(old));
    await expectLater(
      vault.unlockWithRecovery(old),
      throwsA(isA<VaultWrongRecoveryKeyException>()),
    );
    await vault.unlockWithRecovery(fresh);
  });

  test('extra password needs both locks', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    final id = await vault.save(
      u,
      header: header(),
      body: body,
      extraPassword: 'extra-1',
    );

    expect((await vault.readList(u)).single.hasExtraLock, isTrue);
    await expectLater(
      vault.readBody(u, id),
      throwsA(isA<VaultExtraPasswordRequiredException>()),
    );
    await expectLater(
      vault.readBody(u, id, extraPassword: 'wrong'),
      throwsA(isA<VaultWrongExtraPasswordException>()),
    );
    expect(await vault.readBody(u, id, extraPassword: 'extra-1'), body);

    // Editing without the extra password is refused; removing the lock works.
    await expectLater(
      vault.save(u, id: id, header: header(), body: body),
      throwsA(isA<VaultExtraPasswordRequiredException>()),
    );
    await vault.save(
      u,
      id: id,
      header: header(),
      body: body,
      removeExtraLock: true,
    );
    expect(await vault.readBody(u, id), body);
  });

  test('same plaintext gets different nonces and ciphertexts', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    await vault.save(u, id: 'a', header: header(), body: body);
    await vault.save(u, id: 'b', header: header(), body: body);
    VaultBox bodyOf(String id) => VaultBox.fromJson(
      (jsonDecode(Hive.box<String>(VaultService.entriesBoxName).get(id)!)
          as Map<String, dynamic>)['body'],
    );
    final a = bodyOf('a');
    final b = bodyOf('b');
    expect(a.nonce, isNot(b.nonce));
    expect(a.cipher, isNot(b.cipher));
  });

  test('tampered ciphertext throws a corrupt exception', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    final id = await vault.save(u, header: header(), body: body);
    final box = Hive.box<String>(VaultService.entriesBoxName);
    final rec = box.get(id)!;
    // Flip one base64 char inside the body ciphertext.
    final i = rec.indexOf('"body"');
    final c = rec.indexOf('"c":"', i) + 5;
    final flipped = rec[c] == 'A' ? 'B' : 'A';
    await box.put(id, rec.replaceRange(c, c + 1, flipped));
    await expectLater(
      vault.readBody(u, id),
      throwsA(isA<VaultCorruptException>()),
    );
  });

  test('secret phrase: default before setup, custom after', () async {
    expect(vault.matchesSecretPhrase('افتح الخزنة'), isTrue);
    expect(vault.matchesSecretPhrase('افتح الخزنه!'), isTrue);
    expect(vault.matchesSecretPhrase('hello'), isFalse);
    expect(vault.matchesSecretPhrase(''), isFalse);

    await vault.setup(pw);
    expect(vault.matchesSecretPhrase('افتح الخزنة'), isTrue);
    final u = await vault.unlock(pw);
    await vault.setSecretPhrase(u, 'يا فتاح يا عليم');
    expect(vault.matchesSecretPhrase('افتح الخزنة'), isFalse);
    expect(vault.matchesSecretPhrase('يا فتاح يا عليم'), isTrue);
    expect(vault.matchesSecretPhrase('  يَا فَتَّاح، يا عليم؟ '), isTrue);
    expect(vault.matchesSecretPhrase('يا فتاح'), isFalse);
  });

  test('secret phrase given at setup', () async {
    await vault.setup(pw, secretPhrase: 'سمسم افتح');
    expect(vault.matchesSecretPhrase('سمسم افتح'), isTrue);
    expect(vault.matchesSecretPhrase('افتح الخزنة'), isFalse);
  });

  test('wipe removes everything and kills the session', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    await vault.save(u, header: header(), body: body);
    await vault.wipeVault(u);
    expect(vault.isSetUp, isFalse);
    expect(Hive.box<String>(VaultService.entriesBoxName).isEmpty, isTrue);
    expect(Hive.box<String>(VaultService.metaBoxName).isEmpty, isTrue);
    expect(u.isWiped, isTrue);
    await expectLater(vault.unlock(pw), throwsA(isA<VaultNotSetUpException>()));
  });

  test('a wiped or stale session cannot be used', () async {
    await vault.setup(pw);
    final u = await vault.unlock(pw);
    u.wipe();
    expect(() => u.dek, throwsA(isA<VaultSessionInvalidException>()));
    await expectLater(
      vault.readList(u),
      throwsA(isA<VaultSessionInvalidException>()),
    );

    final stale = VaultUnlock(VaultCrypto.randomBytes(32));
    await expectLater(
      vault.readList(stale),
      throwsA(isA<VaultSessionInvalidException>()),
    );
  });

  test('wipe zeroes the key bytes', () {
    final key = VaultCrypto.randomBytes(32);
    VaultUnlock(key).wipe();
    expect(key.every((b) => b == 0), isTrue);
  });

  test('models never print their values', () {
    expect(body.toString(), isNot(contains('S3cret')));
    expect(body.fields.first.toString(), isNot(contains('S3cret')));
    expect(header().toString(), isNot(contains('جيميل')));
  });

  test('no plaintext reaches the Hive files', () async {
    const phrase = 'عبارة سرية مميزة';
    await vault.setup(pw, secretPhrase: phrase);
    final u = await vault.unlock(pw);
    await vault.save(u, header: header('عنوان فريد جداً'), body: body);
    await vault.save(
      u,
      header: header('title-two-unique'),
      body: body,
      extraPassword: 'extra-pass-unique',
    );
    await vault.setSecretPhrase(u, phrase);
    await Hive.box<String>(VaultService.entriesBoxName).flush();
    await Hive.box<String>(VaultService.metaBoxName).flush();

    final needles = [
      'عنوان فريد جداً',
      'title-two-unique',
      'S3cret-Value-XYZ',
      'ملاحظة سرية جداً',
      'الباسورد',
      'ماما',
      'عبارة سرية مميزة',
      'سرية',
      pw,
      'extra-pass-unique',
      'جيميل',
    ];
    var files = 0;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      files++;
      final bytes = f.readAsBytesSync();
      for (final n in needles) {
        expect(
          _containsBytes(bytes, utf8.encode(n)),
          isFalse,
          reason: '$n (utf8) found in ${f.path}',
        );
        expect(
          _containsBytes(bytes, _utf16le(n)),
          isFalse,
          reason: '$n (utf16) found in ${f.path}',
        );
      }
    }
    expect(files, greaterThan(0));
  });
}

List<int> _utf16le(String s) => [
  for (final c in s.codeUnits) ...[c & 0xFF, c >> 8],
];

bool _containsBytes(List<int> hay, List<int> needle) {
  if (needle.isEmpty) return false;
  outer:
  for (var i = 0; i + needle.length <= hay.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}
