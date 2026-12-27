import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/api_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    Duration requestTimeout = const Duration(seconds: 45),
  }) : _baseUrl = _normalizeBaseUrl(baseUrl),
       _client = httpClient ?? http.Client(),
       _timeout = requestTimeout;

  String _baseUrl;
  final http.Client _client;
  final Duration _timeout;

  String? accessToken;
  String? refreshToken;

  /// Callback invoked when tokens are rotated via `/auth/refresh`.
  Future<void> Function(TokenPair pair)? onTokensRefreshed;

  /// Callback invoked when refresh fails and the user must sign in again.
  VoidCallback? onSessionExpired;

  Completer<bool>? _refreshCompleter;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = _normalizeBaseUrl(newBaseUrl);
  }

  static String _normalizeBaseUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final full = '$_baseUrl/api/v1$normalizedPath';
    return Uri.parse(full).replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers({
    bool includeJsonContentType = false,
    bool includeAuth = true,
  }) {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
    };
    if (includeJsonContentType) {
      headers[HttpHeaders.contentTypeHeader] =
          'application/json; charset=UTF-8';
    }
    if (includeAuth && accessToken != null && accessToken!.isNotEmpty) {
      headers[HttpHeaders.authorizationHeader] = 'Bearer $accessToken';
    }
    return headers;
  }

  Future<HealthStatus> checkHealth() async {
    final response = await _send(
      () => _client.get(_uri('/health'), headers: _headers(includeAuth: false)),
    );
    _ensureSuccess(response, const {200});
    final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
    return HealthStatus.fromJson(jsonMap);
  }

  Future<TokenPair> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/auth/register'),
        headers: _headers(includeJsonContentType: true, includeAuth: false),
        body: jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
        }),
      ),
    );
    _ensureSuccess(response, const {201});
    return TokenPair.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<TokenPair> login({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/auth/login'),
        headers: _headers(includeJsonContentType: true, includeAuth: false),
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );
    _ensureSuccess(response, const {200});
    return TokenPair.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> logout() async {
    try {
      await _authorizedRequest(
        () => _client.post(
          _uri('/auth/logout'),
          headers: _headers(includeJsonContentType: true),
          body: jsonEncode({'refresh_token': refreshToken}),
        ),
      );
    } on ApiException {
      // Clear local session even if remote logout fails.
    }
  }

  Future<UserProfile> getMe() async {
    final response = await _authorizedRequest(
      () => _client.get(_uri('/users/me'), headers: _headers()),
    );
    _ensureSuccess(response, const {200});
    return UserProfile.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<UserProfile> updateMe({
    String? fullName,
    bool? voiceResponsesEnabled,
    String? themePreference,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName.trim();
    if (voiceResponsesEnabled != null) {
      body['voice_responses_enabled'] = voiceResponsesEnabled;
    }
    if (themePreference != null) body['theme_preference'] = themePreference;

    final response = await _authorizedRequest(
      () => _client.patch(
        _uri('/users/me'),
        headers: _headers(includeJsonContentType: true),
        body: jsonEncode(body),
      ),
    );
    _ensureSuccess(response, const {200});
    return UserProfile.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteMe() async {
    final response = await _authorizedRequest(
      () => _client.delete(_uri('/users/me'), headers: _headers()),
    );
    _ensureSuccess(response, const {204});
  }

  Future<AnalysisDetail> createAnalysis({
    required Uint8List imageBytes,
    required String filename,
    String ocrText = '',
  }) async {
    final response = await _authorizedRequest(() async {
      final request = http.MultipartRequest('POST', _uri('/analyses'));
      if (accessToken != null && accessToken!.isNotEmpty) {
        request.headers[HttpHeaders.authorizationHeader] =
            'Bearer $accessToken';
      }
      request.fields['ocr_text'] = ocrText.trim();
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: filename,
          contentType: MediaType('image', 'jpeg'),
        ),
      );
      final streamed = await _client.send(request).timeout(_timeout);
      return http.Response.fromStream(streamed);
    });
    _ensureSuccess(response, const {201});
    return AnalysisDetail.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<AnalysisListResponse> listAnalyses({
    int limit = 20,
    int offset = 0,
    String? category,
  }) async {
    final query = <String, String>{
      'limit': limit.toString(),
      'offset': offset.toString(),
      if (category != null && category.isNotEmpty) 'category': category,
    };
    final response = await _authorizedRequest(
      () => _client.get(_uri('/analyses', query), headers: _headers()),
    );
    _ensureSuccess(response, const {200});
    return AnalysisListResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<AnalysisDetail> getAnalysis(String id) async {
    final response = await _authorizedRequest(
      () => _client.get(_uri('/analyses/$id'), headers: _headers()),
    );
    _ensureSuccess(response, const {200});
    return AnalysisDetail.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<Uint8List> fetchAnalysisImageBytes(
    String id, {
    String variant = 'full',
  }) async {
    final response = await _authorizedRequest(
      () => _client.get(
        _uri('/analyses/$id/image', {'variant': variant}),
        headers: {
          if (accessToken != null && accessToken!.isNotEmpty)
            HttpHeaders.authorizationHeader: 'Bearer $accessToken',
        },
      ),
    );
    _ensureSuccess(response, const {200});
    return response.bodyBytes;
  }

  Future<AnalysisDetail> updateAnalysis(
    String id, {
    String? title,
    bool? isSaved,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title.trim();
    if (isSaved != null) body['is_saved'] = isSaved;

    final response = await _authorizedRequest(
      () => _client.patch(
        _uri('/analyses/$id'),
        headers: _headers(includeJsonContentType: true),
        body: jsonEncode(body),
      ),
    );
    _ensureSuccess(response, const {200});
    return AnalysisDetail.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> deleteAnalysis(String id) async {
    final response = await _authorizedRequest(
      () => _client.delete(_uri('/analyses/$id'), headers: _headers()),
    );
    _ensureSuccess(response, const {204});
  }

  Future<void> clearAllAnalyses() async {
    final response = await _authorizedRequest(
      () => _client.delete(_uri('/analyses'), headers: _headers()),
    );
    _ensureSuccess(response, const {204});
  }

  Future<AskQuestionResponse> askQuestion({
    required String analysisId,
    required String question,
  }) async {
    final response = await _authorizedRequest(
      () => _client.post(
        _uri('/analyses/$analysisId/messages'),
        headers: _headers(includeJsonContentType: true),
        body: jsonEncode({'question': question.trim()}),
      ),
    );
    _ensureSuccess(response, const {201});
    return AskQuestionResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<http.Response> _authorizedRequest(
    Future<http.Response> Function() requestFn, {
    bool allowRefresh = true,
  }) async {
    final response = await _send(requestFn);
    if (response.statusCode == 401 &&
        allowRefresh &&
        refreshToken != null &&
        refreshToken!.isNotEmpty) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _authorizedRequest(requestFn, allowRefresh: false);
      }
      onSessionExpired?.call();
      throw const ApiException(
        'Session expired. Please sign in again.',
        statusCode: 401,
      );
    }
    return response;
  }

  Future<bool> _tryRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    final completer = Completer<bool>();
    _refreshCompleter = completer;

    try {
      final token = refreshToken;
      if (token == null || token.isEmpty) {
        completer.complete(false);
        return false;
      }

      final response = await _send(
        () => _client.post(
          _uri('/auth/refresh'),
          headers: _headers(includeJsonContentType: true, includeAuth: false),
          body: jsonEncode({'refresh_token': token}),
        ),
      );

      if (response.statusCode != 200) {
        completer.complete(false);
        return false;
      }

      final pair = TokenPair.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      accessToken = pair.accessToken;
      refreshToken = pair.refreshToken;
      if (onTokensRefreshed != null) {
        await onTokensRefreshed!(pair);
      }
      completer.complete(true);
      return true;
    } catch (_) {
      completer.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() fn) async {
    try {
      return await fn().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Check your connection and server URL.',
      );
    } on SocketException {
      throw ApiException(
        'Cannot reach server at $_baseUrl. Check your internet connection or Server URL.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }
  }

  void _ensureSuccess(http.Response response, Set<int> expectedCodes) {
    if (expectedCodes.contains(response.statusCode)) return;

    String message = 'Request failed (${response.statusCode}).';
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final detail = decoded['detail'];
          if (detail is String && detail.trim().isNotEmpty) {
            message = detail.trim();
          } else if (detail is List && detail.isNotEmpty) {
            final first = detail.first;
            if (first is Map<String, dynamic> && first['msg'] is String) {
              message = first['msg'] as String;
            }
          }
        }
      } catch (_) {
        // Leave fallback status message.
      }
    }
    throw ApiException(message, statusCode: response.statusCode);
  }
}
