import 'package:flutter/foundation.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/api_client.dart';

enum AuthMode { login, register }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  final AuthRepository _authRepository;

  AuthMode _mode = AuthMode.login;
  AuthMode get mode => _mode;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void setMode(AuthMode newMode) {
    if (_mode == newMode) return;
    _mode = newMode;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> submit({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_mode == AuthMode.login) {
        await _authRepository.login(email: email, password: password);
      } else {
        await _authRepository.register(
          fullName: fullName,
          email: email,
          password: password,
        );
      }
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
