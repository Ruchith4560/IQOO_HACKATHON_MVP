import 'package:flutter/foundation.dart';

@immutable
class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.aiConfigured,
    required this.model,
  });

  final String status;
  final String service;
  final bool aiConfigured;
  final String model;

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? '',
      aiConfigured: json['ai_configured'] as bool? ?? false,
      model: json['model'] as String? ?? '',
    );
  }
}

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.voiceResponsesEnabled,
    required this.themePreference,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final bool voiceResponsesEnabled;
  final String themePreference; // 'system' | 'light' | 'dark'
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      voiceResponsesEnabled: json['voice_responses_enabled'] as bool? ?? false,
      themePreference: json['theme_preference'] as String? ?? 'system',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'full_name': fullName,
    'voice_responses_enabled': voiceResponsesEnabled,
    'theme_preference': themePreference,
    'created_at': createdAt.toIso8601String(),
  };

  UserProfile copyWith({
    String? fullName,
    bool? voiceResponsesEnabled,
    String? themePreference,
  }) {
    return UserProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      voiceResponsesEnabled:
          voiceResponsesEnabled ?? this.voiceResponsesEnabled,
      themePreference: themePreference ?? this.themePreference,
      createdAt: createdAt,
    );
  }
}

@immutable
class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresInSeconds,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresInSeconds;
  final UserProfile user;

  factory TokenPair.fromJson(Map<String, dynamic> json) {
    return TokenPair(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      tokenType: json['token_type'] as String? ?? 'bearer',
      expiresInSeconds: (json['expires_in_seconds'] as num?)?.toInt() ?? 900,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

@immutable
class ExtractedFact {
  const ExtractedFact({
    required this.label,
    required this.value,
    required this.source,
    required this.confidence,
  });

  final String label;
  final String value;
  final String source; // 'VISIBLE_TEXT' | 'IMAGE_OBSERVATION'
  final String confidence; // 'HIGH' | 'MEDIUM' | 'LOW'

  factory ExtractedFact.fromJson(Map<String, dynamic> json) {
    return ExtractedFact(
      label: json['label'] as String? ?? '',
      value: json['value'] as String? ?? '',
      source: json['source'] as String? ?? 'IMAGE_OBSERVATION',
      confidence: json['confidence'] as String? ?? 'MEDIUM',
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'source': source,
    'confidence': confidence,
  };
}

@immutable
class SmartInsight {
  const SmartInsight({
    required this.title,
    required this.detail,
    required this.isInference,
  });

  final String title;
  final String detail;
  final bool isInference;

  factory SmartInsight.fromJson(Map<String, dynamic> json) {
    return SmartInsight(
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      isInference: json['is_inference'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'detail': detail,
    'is_inference': isInference,
  };
}

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.analysisId,
    required this.role,
    required this.content,
    required this.createdAt,
    this.uncertaintyFlag,
  });

  final String id;
  final String analysisId;
  final String role; // 'user' | 'assistant'
  final String content;
  final String? uncertaintyFlag;
  final DateTime createdAt;

  bool get isUser => role == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      analysisId: json['analysis_id'] as String? ?? '',
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      uncertaintyFlag: json['uncertainty_flag'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

@immutable
class AnalysisSummary {
  const AnalysisSummary({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.isSaved,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String category;
  final String summary;
  final bool isSaved;
  final String imageUrl;
  final String thumbnailUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AnalysisSummary.fromJson(Map<String, dynamic> json) {
    return AnalysisSummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      category: json['category'] as String? ?? 'OTHER',
      summary: json['summary'] as String? ?? '',
      isSaved: json['is_saved'] as bool? ?? true,
      imageUrl: json['image_url'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

@immutable
class AnalysisDetail {
  const AnalysisDetail({
    required this.id,
    required this.title,
    required this.category,
    required this.ocrText,
    required this.summary,
    required this.extractedFacts,
    required this.insights,
    required this.suggestedQuestions,
    required this.modelUsed,
    required this.isSaved,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
    this.uncertaintyNote,
    this.safetyDisclaimer,
  });

  final String id;
  final String title;
  final String category;
  final String ocrText;
  final String summary;
  final List<ExtractedFact> extractedFacts;
  final List<SmartInsight> insights;
  final List<String> suggestedQuestions;
  final String? uncertaintyNote;
  final String? safetyDisclaimer;
  final String modelUsed;
  final bool isSaved;
  final String imageUrl;
  final String thumbnailUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ChatMessage> messages;

  factory AnalysisDetail.fromJson(Map<String, dynamic> json) {
    final factsRaw = json['extracted_facts'] as List<dynamic>? ?? const [];
    final insightsRaw = json['insights'] as List<dynamic>? ?? const [];
    final questionsRaw =
        json['suggested_questions'] as List<dynamic>? ?? const [];
    final messagesRaw = json['messages'] as List<dynamic>? ?? const [];

    return AnalysisDetail(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      category: json['category'] as String? ?? 'OTHER',
      ocrText: json['ocr_text'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      extractedFacts: factsRaw
          .whereType<Map<String, dynamic>>()
          .map(ExtractedFact.fromJson)
          .toList(growable: false),
      insights: insightsRaw
          .whereType<Map<String, dynamic>>()
          .map(SmartInsight.fromJson)
          .toList(growable: false),
      suggestedQuestions: questionsRaw
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(growable: false),
      uncertaintyNote: json['uncertainty_note'] as String?,
      safetyDisclaimer: json['safety_disclaimer'] as String?,
      modelUsed: json['model_used'] as String? ?? '',
      isSaved: json['is_saved'] as bool? ?? true,
      imageUrl: json['image_url'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      messages: messagesRaw
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList(growable: false),
    );
  }

  AnalysisDetail copyWith({
    String? title,
    bool? isSaved,
    List<ChatMessage>? messages,
    List<String>? suggestedQuestions,
  }) {
    return AnalysisDetail(
      id: id,
      title: title ?? this.title,
      category: category,
      ocrText: ocrText,
      summary: summary,
      extractedFacts: extractedFacts,
      insights: insights,
      suggestedQuestions: suggestedQuestions ?? this.suggestedQuestions,
      uncertaintyNote: uncertaintyNote,
      safetyDisclaimer: safetyDisclaimer,
      modelUsed: modelUsed,
      isSaved: isSaved ?? this.isSaved,
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
      messages: messages ?? this.messages,
    );
  }
}

@immutable
class AnalysisListResponse {
  const AnalysisListResponse({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<AnalysisSummary> items;
  final int total;
  final int limit;
  final int offset;

  factory AnalysisListResponse.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] as List<dynamic>? ?? const [];
    return AnalysisListResponse(
      items: itemsRaw
          .whereType<Map<String, dynamic>>()
          .map(AnalysisSummary.fromJson)
          .toList(growable: false),
      total: (json['total'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class AskQuestionResponse {
  const AskQuestionResponse({
    required this.userMessage,
    required this.assistantMessage,
    required this.suggestedFollowups,
  });

  final ChatMessage userMessage;
  final ChatMessage assistantMessage;
  final List<String> suggestedFollowups;

  factory AskQuestionResponse.fromJson(Map<String, dynamic> json) {
    final followupsRaw =
        json['suggested_followups'] as List<dynamic>? ?? const [];
    return AskQuestionResponse(
      userMessage: ChatMessage.fromJson(
        json['user_message'] as Map<String, dynamic>,
      ),
      assistantMessage: ChatMessage.fromJson(
        json['assistant_message'] as Map<String, dynamic>,
      ),
      suggestedFollowups: followupsRaw
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(growable: false),
    );
  }
}
