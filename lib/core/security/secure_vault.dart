import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted platform-backed credential store.
/// - Android: EncryptedSharedPreferences backed by Android Keystore.
/// - iOS: Keychain with first_unlock accessibility.
class SecureVault {
  static const _androidOptions = AndroidOptions(encryptedSharedPreferences: true);
  static const _iosOptions = IOSOptions(accessibility: KeychainAccessibility.first_unlock);

  final FlutterSecureStorage _storage;

  SecureVault({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: _androidOptions,
              iOptions: _iosOptions,
            );

  static String providerKeySlot(String provider) => 'api_key_${provider.toLowerCase()}';
  static const String desktopTokenSlot = 'desktop_pairing_token';

  Future<void> setSecret(String key, String value) async {
    try {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        await _storage.delete(key: key);
        return;
      }
      await _storage.write(key: key, value: trimmed);
    } catch (_) {}
  }

  Future<String> getSecret(String key) async {
    try {
      return (await _storage.read(key: key))?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> deleteSecret(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }

  Future<bool> hasSecret(String key) async {
    return (await getSecret(key)).isNotEmpty;
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  static String mask(String secret) {
    final s = secret.trim();
    if (s.isEmpty) return 'Not configured';
    if (s.length <= 8) return List.filled(s.length, '•').join();
    return '${s.substring(0, 4)}••••••••${s.substring(s.length - 4)}';
  }
}
