import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._authService);

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  bool get isWorker => _currentUser?.role == UserRole.worker;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<String?> loadRememberedIdentifier() =>
      _authService.getRememberedIdentifier();

  Future<bool> loadRememberMeFlag() => _authService.getRememberMeFlag();

  Future<bool> login({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await _authService.login(
        identifier: identifier,
        password: password,
        rememberMe: rememberMe,
      );
      if (user == null) {
        _error = 'Invalid username/mobile number or password.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}
