import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/worker_model.dart';
import 'local_demo_store.dart';
import 'secure_token_storage.dart';

abstract class AuthService {
  Future<UserModel?> login({
    required String identifier,
    required String password,
    bool rememberMe = false,
  });
  Future<void> logout();
  Future<String?> getRememberedIdentifier();
  Future<bool> getRememberMeFlag();
}

class LocalAuthService implements AuthService {
  static const _rememberMeKey = 'buildtrack_remember_me';
  static const _savedUsernameKey = 'buildtrack_saved_username';

  final LocalDemoStore _store;
  final TokenStorage _tokenStorage;

  LocalAuthService(this._store, this._tokenStorage);

  @override
  Future<UserModel?> login({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) async {
    final normalized = identifier.trim().toLowerCase();

    UserModel? matched;

    // 1. Check Admin credentials (username or mobile)
    if ((normalized == _store.adminUser.username.toLowerCase() ||
            normalized == _store.adminUser.mobileNumber) &&
        password == _store.adminUser.password) {
      matched = _store.adminUser;
    }

    // 2. Check Worker credentials (username or mobile)
    if (matched == null) {
      for (final worker in _store.workers) {
        final matchId = normalized == worker.username.toLowerCase() ||
            normalized == worker.mobileNumber ||
            normalized == worker.id.toLowerCase();
        if (matchId && password == worker.password) {
          if (worker.status == WorkerStatus.inactive) {
            throw Exception(
              'Your worker account is currently inactive. Contact the contractor.',
            );
          }
          matched = UserModel(
            id: 'USR-${worker.id}',
            username: worker.username,
            password: worker.password,
            fullName: worker.fullName,
            role: UserRole.worker,
            mobileNumber: worker.mobileNumber,
            workerId: worker.id,
          );
          break;
        }
      }
    }

    if (matched == null) {
      return null;
    }

    await _tokenStorage.saveTokens(
      accessToken: 'demo_jwt_${matched.role.name}_${matched.id}',
      refreshToken: 'demo_refresh_${matched.id}',
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_rememberMeKey, rememberMe);
      if (rememberMe) {
        await prefs.setString(_savedUsernameKey, identifier.trim());
      } else {
        await prefs.remove(_savedUsernameKey);
      }
    } catch (_) {
      // Safe fallback in unit tests.
    }

    return matched;
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.clearTokens();
  }

  @override
  Future<String?> getRememberedIdentifier() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool(_rememberMeKey) ?? false;
      if (!remember) return null;
      return prefs.getString(_savedUsernameKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> getRememberMeFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_rememberMeKey) ?? false;
    } catch (_) {
      return false;
    }
  }
}
