import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Argon2id cost settings. Stored in the vault meta so they can be raised.
class KdfParams {
  /// Memory in KiB.
  final int memory;
  final int iterations;
  final int parallelism;

  const KdfParams({
    required this.memory,
    required this.iterations,
    required this.parallelism,
  });

  /// 32 MiB, t=3: under a second on a phone, above the OWASP minimum
  /// (19456 KiB, t=2, p=1).
  static const standard = KdfParams(
    memory: 32768,
    iterations: 3,
    parallelism: 1,
  );

  /// Cheap settings for tests only.
  static const test = KdfParams(memory: 16, iterations: 1, parallelism: 1);

  Map<String, dynamic> toJson() => {
    'm': memory,
    't': iterations,
    'p': parallelism,
  };

  factory KdfParams.fromJson(Map<String, dynamic> j) => KdfParams(
    memory: j['m'] as int,
    iterations: j['t'] as int,
    parallelism: j['p'] as int,
  );
}

/// An AES-GCM result: nonce, ciphertext and tag, base64 in JSON.
class VaultBox {
  final Uint8List nonce;
  final Uint8List cipher;
  final Uint8List tag;

  const VaultBox(this.nonce, this.cipher, this.tag);

  Map<String, dynamic> toJson() => {
    'n': base64.encode(nonce),
    'c': base64.encode(cipher),
    't': base64.encode(tag),
  };

  factory VaultBox.fromJson(Map<String, dynamic> j) => VaultBox(
    base64.decode(j['n'] as String),
    base64.decode(j['c'] as String),
    base64.decode(j['t'] as String),
  );
}

/// Thrown when the GCM tag does not verify (wrong key or tampered data).
class VaultMacException implements Exception {
  const VaultMacException();
}

/// Low-level primitives: Argon2id, AES-256-GCM, randomness.
abstract final class VaultCrypto {
  static final _aes = AesGcm.with256bits();
  static final _rng = Random.secure();

  static Uint8List randomBytes(int n) =>
      Uint8List.fromList(List.generate(n, (_) => _rng.nextInt(256)));

  /// Argon2id off the UI isolate. The password String itself can't be zeroed
  /// in Dart; only the byte copies are.
  static Future<Uint8List> deriveKey(
    String password,
    Uint8List salt,
    KdfParams p,
  ) {
    final pw = Uint8List.fromList(utf8.encode(password));
    return Isolate.run(() => argon2id(pw, salt, p));
  }

  /// Synchronous Argon2id (32-byte output); wipes [password] afterwards.
  static Future<Uint8List> argon2id(
    Uint8List password,
    Uint8List salt,
    KdfParams p,
  ) async {
    final kdf = DartArgon2id(
      parallelism: p.parallelism,
      memory: p.memory,
      iterations: p.iterations,
      hashLength: 32,
      maxIsolates: 1,
    );
    try {
      final key = await kdf.deriveKey(
        secretKey: SecretKey(password),
        nonce: salt,
      );
      return Uint8List.fromList(await key.extractBytes());
    } finally {
      password.fillRange(0, password.length, 0);
    }
  }

  /// Encrypts [plain] with a fresh random nonce. [aad] binds the context.
  static Future<VaultBox> encrypt(
    List<int> plain,
    Uint8List key, {
    List<int> aad = const [],
  }) async {
    final box = await _aes.encrypt(
      plain,
      secretKey: SecretKey(key),
      nonce: randomBytes(12),
      aad: aad,
    );
    return VaultBox(
      Uint8List.fromList(box.nonce),
      Uint8List.fromList(box.cipherText),
      Uint8List.fromList(box.mac.bytes),
    );
  }

  /// Throws [VaultMacException] on a wrong key or tampered data.
  static Future<Uint8List> decrypt(
    VaultBox box,
    Uint8List key, {
    List<int> aad = const [],
  }) async {
    try {
      final plain = await _aes.decrypt(
        SecretBox(box.cipher, nonce: box.nonce, mac: Mac(box.tag)),
        secretKey: SecretKey(key),
        aad: aad,
      );
      return Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw const VaultMacException();
    }
  }
}
