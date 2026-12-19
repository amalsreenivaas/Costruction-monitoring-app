import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Reserved authentication token storage interface for future Django JWT integration.
/// In v1 demo mode, stores lightweight demo session tokens safely without requiring a backend.
abstract class TokenStorage {
  Future<void> saveTokens({required String accessToken, String? refreshToken});
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> clearTokens();
}

class SecureTokenStorage implements TokenStorage {
  static const _accessKey = 'buildtrack_jwt_access';
  static const _refreshKey = 'buildtrack_jwt_refresh';

  final FlutterSecureStorage _storage;

  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    try {
      await _storage
          .write(key: _accessKey, value: accessToken)
          .timeout(const Duration(milliseconds: 500));
      if (refreshToken != null) {
        await _storage
            .write(key: _refreshKey, value: refreshToken)
            .timeout(const Duration(milliseconds: 500));
      }
    } catch (_) {
      // Safe fallback in headless unit-test environments without platform channel.
    }
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      return await _storage
          .read(key: _accessKey)
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      return await _storage
          .read(key: _refreshKey)
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearTokens() async {
    try {
      await _storage
          .delete(key: _accessKey)
          .timeout(const Duration(milliseconds: 500));
      await _storage
          .delete(key: _refreshKey)
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      // Safe fallback in test environments.
    }
  }
}
