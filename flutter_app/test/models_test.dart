import 'package:flutter_test/flutter_test.dart';
import 'package:snapsense_ai/data/models/api_models.dart';

void main() {
  group('API models serialization', () {
    test('HealthStatus parses backend response', () {
      final status = HealthStatus.fromJson({
        'status': 'ok',
        'service': 'snapsense-ai-api',
        'ai_configured': true,
        'model': 'gemini-4-hydrogen',
      });

      expect(status.status, 'ok');
      expect(status.aiConfigured, isTrue);
      expect(status.model, 'gemini-4-hydrogen');
    });

    test('TokenPair parses user and token fields', () {
      final pair = TokenPair.fromJson({
        'access_token': 'acc-123',
        'refresh_token': 'ref-456',
        'token_type': 'bearer',
        'expires_in_seconds': 900,
        'user': {
          'id': 'u-1',
          'email': 'test@example.com',
          'full_name': 'Test User',
          'voice_responses_enabled': true,
          'theme_preference': 'dark',
          'created_at': '2026-12-27T00:00:00Z',
        },
      });

      expect(pair.accessToken, 'acc-123');
      expect(pair.refreshToken, 'ref-456');
      expect(pair.expiresInSeconds, 900);
      expect(pair.user.fullName, 'Test User');
      expect(pair.user.voiceResponsesEnabled, isTrue);
      expect(pair.user.themePreference, 'dark');
    });

    test('AnalysisDetail parses nested facts, insights, and messages', () {
      final detail = AnalysisDetail.fromJson({
        'id': 'a-1',
        'title': 'Lab Notice',
        'category': 'NOTICE',
        'ocr_text': 'Submit by Friday',
        'summary': 'Lab submission is due on Friday.',
        'extracted_facts': [
          {
            'label': 'Deadline',
            'value': 'Friday',
            'source': 'VISIBLE_TEXT',
            'confidence': 'HIGH',
          },
        ],
        'insights': [
          {
            'title': 'Action needed',
            'detail': 'Upload the PDF before Friday.',
            'is_inference': true,
          },
        ],
        'suggested_questions': ['What time is it due?'],
        'uncertainty_note': null,
        'safety_disclaimer': null,
        'model_used': 'gemini-4-hydrogen',
        'is_saved': true,
        'image_url': '/api/v1/analyses/a-1/image?variant=full',
        'thumbnail_url': '/api/v1/analyses/a-1/image?variant=thumb',
        'created_at': '2026-12-27T00:00:00Z',
        'updated_at': '2026-12-27T00:00:00Z',
        'messages': [
          {
            'id': 'm-1',
            'analysis_id': 'a-1',
            'role': 'user',
            'content': 'Is it graded?',
            'uncertainty_flag': null,
            'created_at': '2026-12-27T00:01:00Z',
          },
        ],
      });

      expect(detail.title, 'Lab Notice');
      expect(detail.extractedFacts, hasLength(1));
      expect(detail.extractedFacts.first.confidence, 'HIGH');
      expect(detail.insights.first.isInference, isTrue);
      expect(detail.messages.single.isUser, isTrue);
    });
  });
}
