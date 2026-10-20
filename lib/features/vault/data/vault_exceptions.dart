/// Base type for every vault failure.
sealed class VaultException implements Exception {
  final String message;
  const VaultException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Master password is wrong (GCM tag mismatch on the wrapped key).
class VaultWrongPasswordException extends VaultException {
  const VaultWrongPasswordException() : super('Wrong master password');
}

/// Recovery key is wrong.
class VaultWrongRecoveryKeyException extends VaultException {
  const VaultWrongRecoveryKeyException() : super('Wrong recovery key');
}

/// Too many failed attempts; try again after [retryAfter].
class VaultLockedException extends VaultException {
  final Duration retryAfter;
  const VaultLockedException(this.retryAfter) : super('Too many attempts');
}

/// The entry has an extra password and none was given.
class VaultExtraPasswordRequiredException extends VaultException {
  const VaultExtraPasswordRequiredException()
    : super('This entry needs its extra password');
}

/// The entry's extra password is wrong.
class VaultWrongExtraPasswordException extends VaultException {
  const VaultWrongExtraPasswordException() : super('Wrong extra password');
}

/// Stored data failed authentication (tampered or corrupted).
class VaultCorruptException extends VaultException {
  const VaultCorruptException() : super('Vault data is corrupted');
}

/// No entry with that id.
class VaultEntryNotFoundException extends VaultException {
  const VaultEntryNotFoundException() : super('Entry not found');
}

/// The vault was not set up yet.
class VaultNotSetUpException extends VaultException {
  const VaultNotSetUpException() : super('Vault is not set up');
}

/// The vault is already set up.
class VaultAlreadySetUpException extends VaultException {
  const VaultAlreadySetUpException() : super('Vault is already set up');
}

/// The unlock handle was wiped or no longer matches the vault.
class VaultSessionInvalidException extends VaultException {
  const VaultSessionInvalidException() : super('Vault session is not valid');
}
