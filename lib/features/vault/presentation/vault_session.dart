import 'package:mo7spa/features/vault/data/vault_exceptions.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';

/// Holds the vault's [VaultUnlock] from the moment the master password is
/// entered until the user leaves the vault. A plain singleton on purpose:
/// no Bloc state, so nothing key-related ever reaches the state logger.
class VaultSession {
  VaultSession._();
  static final VaultSession instance = VaultSession._();

  VaultUnlock? _unlock;

  bool get isOpen => _unlock != null && !_unlock!.isWiped;

  /// The current unlock; throws [VaultSessionInvalidException] when closed.
  VaultUnlock get unlock {
    final u = _unlock;
    if (u == null || u.isWiped) throw const VaultSessionInvalidException();
    return u;
  }

  /// Starts a session, wiping any previous one.
  void open(VaultUnlock unlock) {
    if (!identical(_unlock, unlock)) _unlock?.wipe();
    _unlock = unlock;
  }

  /// Wipes the key. Safe to call repeatedly.
  void close() {
    _unlock?.wipe();
    _unlock = null;
  }
}
