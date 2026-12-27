import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StoredSession {
  const StoredSession({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

class TokenStorage {
  TokenStorage({FlutterSecureStorage? secureStorage})
    : _secureStorage =
          secureStorage ??
          const FlutterSecureStorage(aOptions: AndroidOptions());

  static const _accessTokenKey = 'snapsense_access_token';
  static const _refreshTokenKey = 'snapsense_refresh_token';
  static const _serverUrlKey = 'snapsense_server_url';
  static const _themeKey = 'snapsense_theme';
  static const _voiceRepliesKey = 'snapsense_voice_replies';

  final FlutterSecureStorage _secureStorage;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
  }

  Future<StoredSession?> readTokens() async {
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return null;
    }
    return StoredSession(accessToken: accessToken, refreshToken: refreshToken);
  }

  Future<void> clearTokens() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
  }

  Future<String?> readServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_serverUrlKey)?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  Future<void> saveServerUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final clean = url?.trim() ?? '';
    if (clean.isEmpty) {
      await prefs.remove(_serverUrlKey);
    } else {
      await prefs.setString(_serverUrlKey, clean);
    }
  }

  Future<String> readThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'system';
  }

  Future<void> saveThemePreference(String theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme);
  }

  Future<bool> readVoiceReplies() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_voiceRepliesKey) ?? false;
  }

  Future<void> saveVoiceReplies(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_voiceRepliesKey, enabled);
  }
}
