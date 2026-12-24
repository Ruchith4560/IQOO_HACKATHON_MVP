package com.snapsense.ai.data.remote

import com.google.gson.annotations.SerializedName

data class RegisterBody(
    val email: String,
    @SerializedName("full_name") val fullName: String,
    val password: String
)

data class LoginBody(
    val email: String,
    val password: String
)

data class RefreshBody(
    @SerializedName("refresh_token") val refreshToken: String
)

data class LogoutBody(
    @SerializedName("refresh_token") val refreshToken: String?
)

data class UpdateProfileBody(
    @SerializedName("full_name") val fullName: String? = null,
    @SerializedName("voice_responses_enabled") val voiceResponsesEnabled: Boolean? = null,
    @SerializedName("theme_preference") val themePreference: String? = null
)

data class UserDto(
    val id: String,
    val email: String,
    @SerializedName("full_name") val fullName: String,
    @SerializedName("voice_responses_enabled") val voiceResponsesEnabled: Boolean,
    @SerializedName("theme_preference") val themePreference: String
)

data class TokenPairDto(
    @SerializedName("access_token") val accessToken: String,
    @SerializedName("refresh_token") val refreshToken: String,
    @SerializedName("expires_in_seconds") val expiresInSeconds: Int,
    val user: UserDto
)

data class ExtractedFactDto(
    val label: String = "",
    val value: String = "",
    val source: String = "VISIBLE_TEXT",
    val confidence: String = "MEDIUM"
)

data class InsightDto(
    val title: String = "",
    val detail: String = "",
    @SerializedName("is_inference") val isInference: Boolean = false
)

data class ChatMessageDto(
    val id: String,
    @SerializedName("analysis_id") val analysisId: String,
    val role: String,
    val content: String,
    @SerializedName("uncertainty_flag") val uncertaintyFlag: String? = null,
    @SerializedName("created_at") val createdAt: String = ""
)

data class AnalysisSummaryDto(
    val id: String,
    val title: String,
    val category: String,
    val summary: String,
    @SerializedName("is_saved") val isSaved: Boolean,
    @SerializedName("image_url") val imageUrl: String,
    @SerializedName("thumbnail_url") val thumbnailUrl: String,
    @SerializedName("created_at") val createdAt: String = ""
)

data class AnalysisListDto(
    val items: List<AnalysisSummaryDto>,
    val total: Int,
    val limit: Int,
    val offset: Int
)

data class AnalysisDetailDto(
    val id: String,
    val title: String,
    val category: String,
    @SerializedName("ocr_text") val ocrText: String,
    val summary: String,
    @SerializedName("extracted_facts") val extractedFacts: List<ExtractedFactDto> = emptyList(),
    val insights: List<InsightDto> = emptyList(),
    @SerializedName("suggested_questions") val suggestedQuestions: List<String> = emptyList(),
    @SerializedName("uncertainty_note") val uncertaintyNote: String? = null,
    @SerializedName("safety_disclaimer") val safetyDisclaimer: String? = null,
    @SerializedName("model_used") val modelUsed: String = "",
    @SerializedName("is_saved") val isSaved: Boolean = true,
    @SerializedName("image_url") val imageUrl: String = "",
    @SerializedName("thumbnail_url") val thumbnailUrl: String = "",
    @SerializedName("created_at") val createdAt: String = "",
    val messages: List<ChatMessageDto> = emptyList()
)

data class AskQuestionBody(val question: String)

data class AskQuestionResponseDto(
    @SerializedName("user_message") val userMessage: ChatMessageDto,
    @SerializedName("assistant_message") val assistantMessage: ChatMessageDto,
    @SerializedName("suggested_followups") val suggestedFollowups: List<String> = emptyList()
)

data class UpdateAnalysisBody(
    val title: String? = null,
    @SerializedName("is_saved") val isSaved: Boolean? = null
)
