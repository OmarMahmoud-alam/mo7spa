import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/dart.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/vault_crypto.dart';
import 'package:mo7spa/features/vault/data/vault_exceptions.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';
import 'package:uuid/uuid.dart';

/// Encrypted vault: a random data key (DEK) encrypts every entry and is
/// itself wrapped by the master password and by a recovery key (Argon2id +
/// AES-256-GCM). Nothing decrypted, and no key, is ever persisted.
///
/// Default KDF: Argon2id m=32768 KiB, t=3, p=1 (above the OWASP minimum of
/// 19456 KiB / t=2 / p=1), stored in the meta so it can be raised later.
class VaultService {
  static const metaBoxName = 'vault_meta_box';
  static const entriesBoxName = 'vault_box';
  static const defaultSecretPhrase = 'افتح الخزنة';

  static const _metaKey = 'meta';
  static const _version = 1;
  static const _freeAttempts = 5;
  static const _baseLock = Duration(seconds: 30);
  static const _maxLock = Duration(hours: 1);
  static const _crockford = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  final KdfParams kdfParams;
  final DateTime Function() _now;

  late Box<String> _metaBox;
  late Box<String> _box;
  Map<String, dynamic>? _meta;

  VaultService({this.kdfParams = KdfParams.standard, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Opens the Hive boxes (Hive must already be initialised).
  Future<void> init() async {
    _metaBox = await Hive.openBox<String>(metaBoxName);
    _box = await Hive.openBox<String>(entriesBoxName);
    _loadMeta();
    _ready = true;
  }

  bool _ready = false;

  /// True once [init] has opened the boxes.
  bool get isReady => _ready;

  void _loadMeta() {
    final raw = _metaBox.get(_metaKey);
    _meta = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  bool get isSetUp => _meta != null;

  /// Remaining lock-out time after too many wrong attempts, else zero.
  Duration get retryAfter {
    final until = _meta?['lockedUntil'] as int?;
    if (until == null) return Duration.zero;
    final left = DateTime.fromMillisecondsSinceEpoch(until).difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  // ---- setup / unlock ----

  /// Creates the vault and returns the recovery key (shown to the user once).
  Future<String> setup(String password, {String? secretPhrase}) async {
    if (isSetUp) throw const VaultAlreadySetUpException();
    if (password.isEmpty) throw ArgumentError('Empty password');
    final dek = VaultCrypto.randomBytes(32);
    final recovery = _newRecoveryKey();
    final meta = <String, dynamic>{
      'v': _version,
      'check': (await VaultCrypto.encrypt(_checkText, dek)).toJson(),
      'failed': 0,
      'lockedUntil': null,
    };
    await _wrapWithPassword(meta, dek, password);
    await _wrapWithRecovery(meta, dek, recovery);
    dek.fillRange(0, dek.length, 0);
    if (secretPhrase != null) _putPhrase(meta, secretPhrase);
    await _saveMeta(meta);
    return _formatRecovery(recovery);
  }

  /// Unlocks with the master password; counts failures for the back-off.
  Future<VaultUnlock> unlock(String password) =>
      _unlock(password, 'pw', const VaultWrongPasswordException());

  /// Unlocks with the recovery key (case and dashes ignored).
  Future<VaultUnlock> unlockWithRecovery(String recoveryKey) => _unlock(
    _normalizeRecovery(recoveryKey),
    'rec',
    const VaultWrongRecoveryKeyException(),
  );

  Future<VaultUnlock> _unlock(
    String secret,
    String slot,
    VaultException wrong,
  ) async {
    final meta = _requireMeta();
    _throwIfBlocked();
    final kek = await VaultCrypto.deriveKey(
      secret,
      _bytes(meta['${slot}Salt']),
      KdfParams.fromJson(meta['${slot}Kdf']),
    );
    try {
      final dek = await VaultCrypto.decrypt(_boxOf(meta['${slot}Wrap']), kek);
      await _setFailures(0);
      return VaultUnlock(dek);
    } on VaultMacException {
      await _setFailures((meta['failed'] as int) + 1);
      throw wrong;
    } finally {
      kek.fillRange(0, kek.length, 0);
    }
  }

  /// Re-wraps the data key with a new password. Entries are untouched.
  Future<void> changePassword(VaultUnlock u, String newPassword) async {
    if (newPassword.isEmpty) throw ArgumentError('Empty password');
    final meta = await _checked(u);
    await _wrapWithPassword(meta, u.dek, newPassword);
    await _saveMeta(meta);
  }

  /// Makes a new recovery key (the old one stops working) and returns it.
  Future<String> regenerateRecoveryKey(VaultUnlock u) async {
    final meta = await _checked(u);
    final recovery = _newRecoveryKey();
    await _wrapWithRecovery(meta, u.dek, recovery);
    await _saveMeta(meta);
    return _formatRecovery(recovery);
  }

  Future<void> _wrapWithPassword(
    Map<String, dynamic> meta,
    Uint8List dek,
    String password,
  ) => _wrap(meta, 'pw', dek, password);

  Future<void> _wrapWithRecovery(
    Map<String, dynamic> meta,
    Uint8List dek,
    String recovery,
  ) => _wrap(meta, 'rec', dek, recovery);

  Future<void> _wrap(
    Map<String, dynamic> meta,
    String slot,
    Uint8List dek,
    String secret,
  ) async {
    final salt = VaultCrypto.randomBytes(16);
    final kek = await VaultCrypto.deriveKey(secret, salt, kdfParams);
    meta['${slot}Kdf'] = kdfParams.toJson();
    meta['${slot}Salt'] = base64.encode(salt);
    meta['${slot}Wrap'] = (await VaultCrypto.encrypt(dek, kek)).toJson();
    kek.fillRange(0, kek.length, 0);
  }

  // ---- entries ----

  /// Decrypts every header. Newest-updated first.
  Future<List<VaultListItem>> readList(VaultUnlock u) async {
    await _checked(u);
    final items = <VaultListItem>[];
    for (final key in _box.keys) {
      final rec = _record(key as String);
      final header = await _decryptJson(
        _boxOf(rec['header']),
        u.dek,
        _aad('h', rec['id'] as String),
      );
      items.add(
        VaultListItem(
          id: rec['id'] as String,
          header: VaultEntryHeader.fromJson(header),
          hasExtraLock: rec['extraSalt'] != null,
        ),
      );
    }
    items.sort((a, b) => b.header.updatedAt.compareTo(a.header.updatedAt));
    return items;
  }

  /// Decrypts one body; needs [extraPassword] when the entry has a lock.
  Future<VaultEntryBody> readBody(
    VaultUnlock u,
    String id, {
    String? extraPassword,
  }) async {
    await _checked(u);
    final rec = _box.containsKey(id) ? _record(id) : null;
    if (rec == null) throw const VaultEntryNotFoundException();
    final extraSalt = rec['extraSalt'] as String?;
    if (extraSalt != null && (extraPassword == null || extraPassword.isEmpty)) {
      throw const VaultExtraPasswordRequiredException();
    }
    final aad = _aad('b', id);
    Map<String, dynamic> json;
    if (extraSalt == null) {
      json = await _decryptJson(_boxOf(rec['body']), u.dek, aad);
    } else {
      final outer = await _decryptBytes(_boxOf(rec['body']), u.dek, aad);
      final inner = VaultBox.fromJson(jsonDecode(utf8.decode(outer)));
      final itemKey = await VaultCrypto.deriveKey(
        extraPassword!,
        _bytes(extraSalt),
        KdfParams.fromJson(rec['extraKdf']),
      );
      try {
        json = jsonDecode(
          utf8.decode(await VaultCrypto.decrypt(inner, itemKey)),
        );
      } on VaultMacException {
        throw const VaultWrongExtraPasswordException();
      } finally {
        itemKey.fillRange(0, itemKey.length, 0);
      }
    }
    return VaultEntryBody.fromJson(json);
  }

  /// Creates or updates an entry and returns its id.
  ///
  /// Editing an extra-locked entry needs [extraPassword] again (the body is
  /// re-encrypted) unless [removeExtraLock] is true.
  Future<String> save(
    VaultUnlock u, {
    String? id,
    required VaultEntryHeader header,
    required VaultEntryBody body,
    String? extraPassword,
    bool removeExtraLock = false,
  }) async {
    await _checked(u);
    final entryId = id ?? const Uuid().v4();
    final existing = _box.containsKey(entryId) ? _record(entryId) : null;
    final hadLock = existing?['extraSalt'] != null;
    final useLock = !removeExtraLock && (extraPassword?.isNotEmpty ?? false);
    if (hadLock && !useLock && !removeExtraLock) {
      throw const VaultExtraPasswordRequiredException();
    }

    final bodyBytes = utf8.encode(jsonEncode(body.toJson()));
    String? extraSalt;
    Uint8List payload = Uint8List.fromList(bodyBytes);
    if (useLock) {
      final salt = VaultCrypto.randomBytes(16);
      final itemKey = await VaultCrypto.deriveKey(
        extraPassword!,
        salt,
        kdfParams,
      );
      final inner = await VaultCrypto.encrypt(payload, itemKey);
      itemKey.fillRange(0, itemKey.length, 0);
      extraSalt = base64.encode(salt);
      payload = Uint8List.fromList(utf8.encode(jsonEncode(inner.toJson())));
    }
    final rec = <String, dynamic>{
      'id': entryId,
      'header': (await VaultCrypto.encrypt(
        utf8.encode(jsonEncode(header.toJson())),
        u.dek,
        aad: _aad('h', entryId),
      )).toJson(),
      'body': (await VaultCrypto.encrypt(
        payload,
        u.dek,
        aad: _aad('b', entryId),
      )).toJson(),
      if (extraSalt != null) 'extraSalt': extraSalt,
      if (extraSalt != null) 'extraKdf': kdfParams.toJson(),
    };
    await _box.put(entryId, jsonEncode(rec));
    return entryId;
  }

  Future<void> delete(VaultUnlock u, String id) async {
    await _checked(u);
    await _box.delete(id);
  }

  // ---- secret phrase ----

  /// True when [text] is the phrase that opens the hidden vault.
  bool matchesSecretPhrase(String text) {
    final key = ArabicText.key(text);
    if (key.isEmpty) return false;
    final hash = _meta?['phraseHash'] as String?;
    if (hash == null) return key == ArabicText.key(defaultSecretPhrase);
    return _phraseHash(_bytes(_meta!['phraseSalt']), key) == hash;
  }

  Future<void> setSecretPhrase(VaultUnlock u, String phrase) async {
    final meta = await _checked(u);
    _putPhrase(meta, phrase);
    await _saveMeta(meta);
  }

  // ---- wipe ----

  /// Deletes every entry and the meta. [u] is wiped too.
  Future<void> wipeVault(VaultUnlock u) async {
    await _checked(u);
    await _box.clear();
    await _metaBox.clear();
    _meta = null;
    u.wipe();
  }

  // ---- backup ----

  /// The vault exactly as stored (still encrypted) for the app backup, or
  /// null when there is no vault. Nothing is decrypted.
  Map<String, dynamic>? exportEncrypted() {
    final meta = _metaBox.get(_metaKey);
    if (meta == null) return null;
    return {
      'meta': meta,
      'entries': {for (final k in _box.keys) k as String: _box.get(k)!},
    };
  }

  /// Replaces the vault with [data] from [exportEncrypted]. Afterwards it
  /// opens with the password and recovery key it had when backed up.
  /// Throws [FormatException] (and changes nothing) for malformed data.
  Future<void> importEncrypted(Map<String, dynamic> data) async {
    final meta = data['meta'];
    final entries = data['entries'];
    const bad = FormatException('بيانات الخزنة في النسخة الاحتياطية تالفة');
    if (meta is! String || entries is! Map) throw bad;
    final Map<String, String> parsed;
    try {
      final m = jsonDecode(meta);
      if (m is! Map || m['pwWrap'] == null || m['check'] == null) throw bad;
      parsed = {
        for (final e in entries.entries) e.key as String: e.value as String,
      };
    } on FormatException {
      throw bad;
    } on TypeError {
      throw bad;
    }
    await _box.clear();
    await _box.putAll(parsed);
    await _metaBox.put(_metaKey, meta);
    _loadMeta();
  }

  // ---- internals ----

  static final _checkText = utf8.encode('vault');

  Map<String, dynamic> _requireMeta() {
    final m = _meta;
    if (m == null) throw const VaultNotSetUpException();
    return m;
  }

  /// Checks [u] holds this vault's key; returns a mutable copy of the meta.
  Future<Map<String, dynamic>> _checked(VaultUnlock u) async {
    final meta = _requireMeta();
    try {
      await VaultCrypto.decrypt(_boxOf(meta['check']), u.dek);
    } on VaultMacException {
      throw const VaultSessionInvalidException();
    }
    return Map<String, dynamic>.from(meta);
  }

  Future<void> _saveMeta(Map<String, dynamic> meta) async {
    await _metaBox.put(_metaKey, jsonEncode(meta));
    _meta = meta;
  }

  void _throwIfBlocked() {
    final wait = retryAfter;
    if (wait > Duration.zero) throw VaultLockedException(wait);
  }

  /// Stores the failure count; from the 5th on, locks 30s doubling to 1h.
  Future<void> _setFailures(int failed) async {
    final meta = Map<String, dynamic>.from(_meta!);
    meta['failed'] = failed;
    meta['lockedUntil'] = null;
    if (failed >= _freeAttempts) {
      final doubled = _baseLock * (1 << min(failed - _freeAttempts, 20));
      final wait = doubled > _maxLock ? _maxLock : doubled;
      meta['lockedUntil'] = _now().add(wait).millisecondsSinceEpoch;
    }
    await _saveMeta(meta);
  }

  Map<String, dynamic> _record(String id) =>
      jsonDecode(_box.get(id)!) as Map<String, dynamic>;

  static List<int> _aad(String part, String id) => utf8.encode('$part:$id');

  static Uint8List _bytes(Object? b64) => base64.decode(b64 as String);

  static VaultBox _boxOf(Object? json) =>
      VaultBox.fromJson(Map<String, dynamic>.from(json as Map));

  /// Decrypts with the data key; failure means tampering, not a bad password.
  Future<Uint8List> _decryptBytes(
    VaultBox box,
    Uint8List key,
    List<int> aad,
  ) async {
    try {
      return await VaultCrypto.decrypt(box, key, aad: aad);
    } on VaultMacException {
      throw const VaultCorruptException();
    }
  }

  Future<Map<String, dynamic>> _decryptJson(
    VaultBox box,
    Uint8List key,
    List<int> aad,
  ) async =>
      jsonDecode(utf8.decode(await _decryptBytes(box, key, aad)))
          as Map<String, dynamic>;

  void _putPhrase(Map<String, dynamic> meta, String phrase) {
    final key = ArabicText.key(phrase);
    if (key.isEmpty) throw ArgumentError('Empty phrase');
    final salt = VaultCrypto.randomBytes(16);
    meta['phraseSalt'] = base64.encode(salt);
    meta['phraseHash'] = _phraseHash(salt, key);
  }

  static String _phraseHash(Uint8List salt, String normalized) {
    final digest = const DartSha256().hashSync([
      ...salt,
      ...utf8.encode(normalized),
    ]);
    return base64.encode(digest.bytes);
  }

  // Recovery key: 160 random bits as 32 Crockford base32 chars, "XXXX-" groups.

  static String _newRecoveryKey() {
    final bytes = VaultCrypto.randomBytes(20);
    final out = StringBuffer();
    var buffer = 0, bits = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | b;
      bits += 8;
      while (bits >= 5) {
        out.write(_crockford[(buffer >> (bits - 5)) & 31]);
        bits -= 5;
      }
      buffer &= (1 << bits) - 1;
    }
    return out.toString();
  }

  static String _formatRecovery(String key) => [
    for (var i = 0; i < key.length; i += 4)
      key.substring(i, min(i + 4, key.length)),
  ].join('-');

  /// Upper-case, drop separators, apply Crockford look-alike fixes.
  static String _normalizeRecovery(String input) => input
      .toUpperCase()
      .replaceAll(RegExp(r'[^0-9A-Z]'), '')
      .replaceAll('O', '0')
      .replaceAll('I', '1')
      .replaceAll('L', '1');
}
