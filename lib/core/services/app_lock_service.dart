import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mo7spa/core/services/storage_service.dart';

/// Biometric / device-passcode lock for the whole app.
///
/// [locked] drives the lock screen; [enabled] is the persisted user setting.
class AppLockController extends ChangeNotifier {
  static const _enabledKey = 'app_lock_enabled';

  /// Locks again after the app has been in the background this long.
  static const gracePeriod = Duration(seconds: 30);

  final StorageService _storage;
  final LocalAuthentication _auth;

  AppLockController(this._storage, {LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  bool _enabled = false;
  bool _locked = false;
  bool _authenticating = false;
  DateTime? _backgroundedAt;

  bool get enabled => _enabled;
  bool get locked => _enabled && _locked;
  bool get authenticating => _authenticating;

  /// Loads the setting; starts locked when the lock is on (cold start).
  Future<void> init() async {
    final stored = await _storage.getData(key: _enabledKey);
    _enabled = stored == true;
    _locked = _enabled;
    notifyListeners();
  }

  /// Whether the device has biometrics or a passcode to authenticate with.
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> _authenticate(String reason) async {
    if (_authenticating) return false;
    _authenticating = true;
    notifyListeners();
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        // Falls back to the device passcode when biometrics fail.
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    } finally {
      _authenticating = false;
      notifyListeners();
    }
  }

  /// Prompts the user; on success the app unlocks.
  Future<bool> unlock() async {
    if (!_enabled) return true;
    final ok = await _authenticate('افتح التطبيق للوصول إلى بياناتك');
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }

  /// Turns the lock on/off. Both directions require authenticating first, so
  /// the lock can't be enabled on a device that can't unlock it.
  Future<bool> setEnabled(bool value) async {
    if (value == _enabled) return true;
    if (value && !await isSupported()) return false;
    final ok = await _authenticate(
      value ? 'أكّد هويتك لتفعيل قفل التطبيق' : 'أكّد هويتك لإلغاء قفل التطبيق',
    );
    if (!ok) return false;
    _enabled = value;
    _locked = false;
    await _storage.saveData(key: _enabledKey, value: value);
    notifyListeners();
    return true;
  }

  void onBackgrounded() {
    _backgroundedAt = DateTime.now();
  }

  /// Re-locks when the app returns after more than [gracePeriod].
  void onResumed() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (!_enabled || since == null) return;
    if (DateTime.now().difference(since) >= gracePeriod) {
      _locked = true;
      notifyListeners();
    }
  }
}
