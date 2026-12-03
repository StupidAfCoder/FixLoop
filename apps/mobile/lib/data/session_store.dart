import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the rotating refresh token between launches (FR-103).
///
/// Only the refresh token is stored: never the password, and never the access
/// token, which is short-lived and reissued on refresh. The value lives in
/// Android's Keystore-backed encrypted storage, so a rooted phone or a backup
/// extraction does not read it in clear.
abstract interface class SessionStore {
  Future<String?> readRefreshToken();

  Future<void> writeRefreshToken(String? token);
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'fixloop.refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readRefreshToken() async {
    try {
      final value = await _storage.read(key: _key);
      if (value == null || value.isEmpty) return null;
      return value;
    } catch (_) {
      // A corrupted keystore entry must never block the sign-in screen.
      return null;
    }
  }

  @override
  Future<void> writeRefreshToken(String? token) async {
    try {
      if (token == null || token.isEmpty) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: token);
      }
    } catch (_) {
      // Failing to persist is a worse session, not a broken app.
    }
  }
}
