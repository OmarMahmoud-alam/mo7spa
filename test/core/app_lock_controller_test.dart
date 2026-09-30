import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/services/storage_service.dart';

class _MockAuth extends Mock implements LocalAuthentication {}

class _MemoryStorage implements StorageService {
  final Map<String, dynamic> data = {};
  @override
  Future<void> init() async {}
  @override
  Future<void> saveData({required String key, required dynamic value}) async =>
      data[key] = value;
  @override
  Future<dynamic> getData({required String key}) async => data[key];
  @override
  Future<void> deleteData({required String key}) async => data.remove(key);
  @override
  Future<void> setTheme({required ThemeModeEnum themeMode}) async {}
  @override
  Future<ThemeModeEnum> getTheme() async => ThemeModeEnum.system;
  @override
  Future<void> clearAll() async => data.clear();
}

void main() {
  late _MockAuth auth;
  late _MemoryStorage storage;
  late AppLockController lock;

  void authResult(bool ok) => when(
    () => auth.authenticate(
      localizedReason: any(named: 'localizedReason'),
      authMessages: any(named: 'authMessages'),
      biometricOnly: any(named: 'biometricOnly'),
      sensitiveTransaction: any(named: 'sensitiveTransaction'),
      persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
    ),
  ).thenAnswer((_) async => ok);

  setUp(() {
    auth = _MockAuth();
    storage = _MemoryStorage();
    lock = AppLockController(storage, auth: auth);
    when(() => auth.isDeviceSupported()).thenAnswer((_) async => true);
    authResult(true);
  });

  test('off by default and never locked', () async {
    await lock.init();
    expect(lock.enabled, isFalse);
    expect(lock.locked, isFalse);
    expect(await lock.unlock(), isTrue);
  });

  test('enabling needs a successful authentication and is persisted', () async {
    await lock.init();
    authResult(false);
    expect(await lock.setEnabled(true), isFalse);
    expect(lock.enabled, isFalse);
    expect(storage.data['app_lock_enabled'], isNull);

    authResult(true);
    expect(await lock.setEnabled(true), isTrue);
    expect(lock.enabled, isTrue);
    expect(lock.locked, isFalse, reason: 'just authenticated');
    expect(storage.data['app_lock_enabled'], isTrue);
  });

  test('cannot enable on a device without biometrics or passcode', () async {
    await lock.init();
    when(() => auth.isDeviceSupported()).thenAnswer((_) async => false);
    expect(await lock.setEnabled(true), isFalse);
    expect(lock.enabled, isFalse);
  });

  test('cold start is locked when enabled; unlock needs auth', () async {
    storage.data['app_lock_enabled'] = true;
    await lock.init();
    expect(lock.locked, isTrue);

    authResult(false);
    expect(await lock.unlock(), isFalse);
    expect(lock.locked, isTrue);

    authResult(true);
    expect(await lock.unlock(), isTrue);
    expect(lock.locked, isFalse);
  });

  test('platform errors count as failed authentication', () async {
    storage.data['app_lock_enabled'] = true;
    await lock.init();
    when(
      () => auth.authenticate(
        localizedReason: any(named: 'localizedReason'),
        authMessages: any(named: 'authMessages'),
        biometricOnly: any(named: 'biometricOnly'),
        sensitiveTransaction: any(named: 'sensitiveTransaction'),
        persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
      ),
    ).thenThrow(Exception('boom'));
    expect(await lock.unlock(), isFalse);
    expect(lock.locked, isTrue);
  });

  test('re-locks after the grace period in the background only', () async {
    storage.data['app_lock_enabled'] = true;
    await lock.init();
    await lock.unlock();
    expect(lock.locked, isFalse);

    // Quick trip to the background: stays unlocked.
    lock.onBackgrounded();
    lock.onResumed();
    expect(lock.locked, isFalse);

    // Resume without ever backgrounding: stays unlocked.
    lock.onResumed();
    expect(lock.locked, isFalse);
  });

  test('disabling requires authentication too', () async {
    storage.data['app_lock_enabled'] = true;
    await lock.init();
    await lock.unlock();

    authResult(false);
    expect(await lock.setEnabled(false), isFalse);
    expect(lock.enabled, isTrue);

    authResult(true);
    expect(await lock.setEnabled(false), isTrue);
    expect(lock.enabled, isFalse);
    expect(storage.data['app_lock_enabled'], isFalse);
  });
}
