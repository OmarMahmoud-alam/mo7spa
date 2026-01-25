import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  /// Save data securely
  static Future<void> save(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  static Future<String?> read(String key) async {
    return await _storage.read(key: key);
  }

  /// Delete specific key
  static Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }

  /// Delete all keys
  static Future<void> clear() async {
    await _storage.deleteAll();
  }

  /// Save user as JSON
  static Future<void> saveUser(Map<String, dynamic> user) async {
    await save("USER", user.toString()); // or jsonEncode(user)
  }

  /// Read user as Map
  static Future<Map<String, dynamic>?> getUser() async {
    final data = await read("USER");
    if (data == null) return null;

    try {
      // If you use jsonEncode/jsonDecode, decode here
      // return jsonDecode(data) as Map<String, dynamic>;
      return {}; // replace with parsed user
    } catch (_) {
      return null;
    }
  }

  /// Delete user only
  static Future<void> deleteUser() async {
    await delete("USER");
  }

  /// Save Hive Key
  static Future<void> saveHiveKey(String key) async {
    await save("HIVE_KEY", key);
  }

  /// Get Hive Key
  static Future<String?> getHiveKey() async {
    return await read("HIVE_KEY");
  }
}
