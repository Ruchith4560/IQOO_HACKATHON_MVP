import 'package:flutter/foundation.dart';

import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/api_client.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required AuthRepository authRepository,
    required AnalysisRepository analysisRepository,
  }) : _authRepository = authRepository,
       _analysisRepository = analysisRepository;

  final AuthRepository _authRepository;
  final AnalysisRepository _analysisRepository;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  Future<void> setTheme(String theme) async {
    await _run(() async {
      await _authRepository.updatePreferences(themePreference: theme);
      _statusMessage = 'Theme updated.';
    });
  }

  Future<void> setVoiceReplies(bool enabled) async {
    await _run(() async {
      await _authRepository.updatePreferences(voiceRepliesEnabled: enabled);
      _statusMessage = enabled
          ? 'Voice replies enabled.'
          : 'Voice replies disabled.';
    });
  }

  Future<void> clearHistory() async {
    await _run(() async {
      await _analysisRepository.clearAllAnalyses();
      _statusMessage = 'Analysis history cleared.';
    });
  }

  Future<void> logout() async {
    await _run(() => _authRepository.logout());
  }

  Future<void> deleteAccount() async {
    await _run(() => _authRepository.deleteAccount());
  }

  Future<void> _run(Future<void> Function() action) async {
    _isBusy = true;
    _statusMessage = null;
    notifyListeners();
    try {
      await action();
    } on ApiException catch (e) {
      _statusMessage = e.message;
    } catch (_) {
      _statusMessage = 'Operation failed. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
