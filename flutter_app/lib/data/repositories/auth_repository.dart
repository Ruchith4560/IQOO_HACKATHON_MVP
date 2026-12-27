import 'package:material_ui/material_ui.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../services/token_storage.dart';

class AuthRepository extends ChangeNotifier {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    required String defaultBaseUrl,
  }) : _apiClient = apiClient,
       _tokenStorage = tokenStorage,
       _defaultBaseUrl = defaultBaseUrl {
    _apiClient.onTokensRefreshed = _persistTokens;
    _apiClient.onSessionExpired = _handleSessionExpired;
  }

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final String _defaultBaseUrl;

  bool _initialized = false;
  bool get initialized => _initialized;

  UserProfile? _user;
  UserProfile? get user => _user;

  bool get isAuthenticated => _user != null;

  HealthStatus? _healthStatus;
  HealthStatus? get healthStatus => _healthStatus;

  String? _healthError;
  String? get healthError => _healthError;

  String _themePreference = 'system';
  String get themePreference => _themePreference;

  ThemeMode get themeMode {
    return switch (_themePreference) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  bool _voiceRepliesEnabled = false;
  bool get voiceRepliesEnabled => _voiceRepliesEnabled;

  String get currentBaseUrl => _apiClient.baseUrl;
  String get defaultBaseUrl => _defaultBaseUrl;

  VoidCallback? onClearUserData;

  Future<void> initialize() async {
    if (_initialized) return;

    final savedUrl = await _tokenStorage.readServerUrl();
    if (savedUrl != null) {
      _apiClient.updateBaseUrl(savedUrl);
    }
    _themePreference = await _tokenStorage.readThemePreference();
    _voiceRepliesEnabled = await _tokenStorage.readVoiceReplies();

    // Check API health in parallel with session restore.
    final healthFuture = refreshHealth();

    final storedSession = await _tokenStorage.readTokens();
    if (storedSession != null) {
      _apiClient.accessToken = storedSession.accessToken;
      _apiClient.refreshToken = storedSession.refreshToken;
      try {
        final profile = await _apiClient.getMe();
        _applyUser(profile);
      } on ApiException catch (e) {
        if (e.statusCode == 401) {
          await _clearLocalSession();
        }
      }
    }

    await healthFuture;
    _initialized = true;
    notifyListeners();
  }

  Future<void> refreshHealth() async {
    try {
      _healthStatus = await _apiClient.checkHealth();
      _healthError = null;
    } on ApiException catch (e) {
      _healthStatus = null;
      _healthError = e.message;
    }
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      await _tokenStorage.saveServerUrl(null);
      _apiClient.updateBaseUrl(_defaultBaseUrl);
    } else {
      await _tokenStorage.saveServerUrl(trimmed);
      _apiClient.updateBaseUrl(trimmed);
    }
    await refreshHealth();
    notifyListeners();
  }

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final pair = await _apiClient.login(email: email, password: password);
    await _applySession(pair);
    return pair.user;
  }

  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final pair = await _apiClient.register(
      fullName: fullName,
      email: email,
      password: password,
    );
    await _applySession(pair);
    return pair.user;
  }

  Future<void> updatePreferences({
    String? fullName,
    String? themePreference,
    bool? voiceRepliesEnabled,
  }) async {
    final updated = await _apiClient.updateMe(
      fullName: fullName,
      themePreference: themePreference,
      voiceResponsesEnabled: voiceRepliesEnabled,
    );
    _applyUser(updated);
    await _tokenStorage.saveThemePreference(_themePreference);
    await _tokenStorage.saveVoiceReplies(_voiceRepliesEnabled);
    notifyListeners();
  }

  Future<void> logout() async {
    await _apiClient.logout();
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _apiClient.deleteMe();
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> _applySession(TokenPair pair) async {
    _apiClient.accessToken = pair.accessToken;
    _apiClient.refreshToken = pair.refreshToken;
    await _tokenStorage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
    );
    _applyUser(pair.user);
    await _tokenStorage.saveThemePreference(_themePreference);
    await _tokenStorage.saveVoiceReplies(_voiceRepliesEnabled);
    notifyListeners();
  }

  void _applyUser(UserProfile profile) {
    _user = profile;
    _themePreference = profile.themePreference;
    _voiceRepliesEnabled = profile.voiceResponsesEnabled;
  }

  Future<void> _persistTokens(TokenPair pair) async {
    await _tokenStorage.saveTokens(
      accessToken: pair.accessToken,
      refreshToken: pair.refreshToken,
    );
    _applyUser(pair.user);
    notifyListeners();
  }

  void _handleSessionExpired() {
    _clearLocalSession().then((_) => notifyListeners());
  }

  Future<void> _clearLocalSession() async {
    _apiClient.accessToken = null;
    _apiClient.refreshToken = null;
    _user = null;
    onClearUserData?.call();
    await _tokenStorage.clearTokens();
  }
}
