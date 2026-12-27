import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:snapsense_ai/data/services/api_client.dart';

void main() {
  test('ApiClient refreshes token on 401 and retries request', () async {
    int meCalls = 0;
    int refreshCalls = 0;
    String? refreshedAccess;

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/v1/users/me') {
        meCalls++;
        if (request.headers['authorization'] == 'Bearer expired-token') {
          return http.Response(jsonEncode({'detail': 'Token expired'}), 401);
        }
        return http.Response(
          jsonEncode({
            'id': 'u-1',
            'email': 'demo@snapsense.ai',
            'full_name': 'Demo User',
            'voice_responses_enabled': false,
            'theme_preference': 'system',
            'created_at': '2026-12-27T00:00:00Z',
          }),
          200,
        );
      }

      if (request.url.path == '/api/v1/auth/refresh') {
        refreshCalls++;
        return http.Response(
          jsonEncode({
            'access_token': 'fresh-token',
            'refresh_token': 'fresh-refresh',
            'token_type': 'bearer',
            'expires_in_seconds': 900,
            'user': {
              'id': 'u-1',
              'email': 'demo@snapsense.ai',
              'full_name': 'Demo User',
              'voice_responses_enabled': false,
              'theme_preference': 'system',
              'created_at': '2026-12-27T00:00:00Z',
            },
          }),
          200,
        );
      }

      return http.Response('Not found', 404);
    });

    final client =
        ApiClient(baseUrl: 'http://localhost:8000', httpClient: mockHttp)
          ..accessToken = 'expired-token'
          ..refreshToken = 'old-refresh'
          ..onTokensRefreshed = (pair) async {
            refreshedAccess = pair.accessToken;
          };

    final user = await client.getMe();

    expect(user.email, 'demo@snapsense.ai');
    expect(meCalls, 2);
    expect(refreshCalls, 1);
    expect(refreshedAccess, 'fresh-token');
    expect(client.refreshToken, 'fresh-refresh');
  });

  test('ApiClient surfaces backend detail message on error', () async {
    final mockHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({'detail': 'Invalid email or password.'}),
        401,
      );
    });

    final client = ApiClient(
      baseUrl: 'http://localhost:8000',
      httpClient: mockHttp,
    );

    await expectLater(
      () => client.login(email: 'a@b.com', password: 'wrong'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Invalid email or password.')
            .having((e) => e.statusCode, 'statusCode', 401),
      ),
    );
  });
}
