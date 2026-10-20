import 'dart:typed_data';

import 'package:mo7spa/features/vault/data/vault_exceptions.dart';

/// A short-lived session handle holding the data key in memory.
///
/// Call [wipe] as soon as the vault is closed. Dart Strings (the typed
/// password) can't be zeroed; only these bytes are.
class VaultUnlock {
  final Uint8List _dek;
  bool _wiped = false;

  VaultUnlock(Uint8List dek) : _dek = dek;

  bool get isWiped => _wiped;

  /// The data key; throws once wiped.
  Uint8List get dek {
    if (_wiped) throw const VaultSessionInvalidException();
    return _dek;
  }

  /// Zeroes the key. The handle is unusable afterwards.
  void wipe() {
    _dek.fillRange(0, _dek.length, 0);
    _wiped = true;
  }
}
