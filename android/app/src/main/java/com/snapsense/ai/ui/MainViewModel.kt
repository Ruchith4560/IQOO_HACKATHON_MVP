package com.snapsense.ai.ui

import android.app.Application
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import coil.ImageLoader
import com.snapsense.ai.data.local.AppPrefs
import com.snapsense.ai.data.remote.AnalysisDetailDto
import com.snapsense.ai.data.remote.AnalysisSummaryDto
import com.snapsense.ai.data.remote.ApiClient
import com.snapsense.ai.data.remote.ChatMessageDto
import com.snapsense.ai.data.remote.UserDto
import com.snapsense.ai.data.repository.SnapSenseRepository
import com.snapsense.ai.platform.ocr.OcrProcessor
import com.snapsense.ai.platform.voice.VoiceManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class AppUiState(
    val onboardingDone: Boolean = false,
    val isAuthenticated: Boolean = false,
    val user: UserDto? = null,
    val themePreference: String = "system",
    val voiceRepliesEnabled: Boolean = false,
    val authLoading: Boolean = false,
    val authError: String? = null,
    val isAnalyzing: Boolean = false,
    val analyzeStepLabel: String = "",
    val analyzeError: String? = null,
    val currentAnalysis: AnalysisDetailDto? = null,
    val chatMessages: List<ChatMessageDto> = emptyList(),
    val chatSuggestions: List<String> = emptyList(),
    val isSendingChat: Boolean = false,
    val chatError: String? = null,
    val historyItems: List<AnalysisSummaryDto> = emptyList(),
    val historyCategory: String? = null,
    val historyLoading: Boolean = false,
    val historyError: String? = null
)

class MainViewModel(application: Application) : AndroidViewModel(application) {
    val prefs = AppPrefs(application)
    private val api = ApiClient.createApi(prefs)
    private val repo = SnapSenseRepository(api, prefs)
    private val ocrProcessor = OcrProcessor()
    val voiceManager = VoiceManager(application)
    val imageLoader: ImageLoader = ApiClient.createAuthenticatedImageLoader(application, prefs)

    private val _state = MutableStateFlow(
        AppUiState(
            onboardingDone = prefs.seenOnboarding,
            isAuthenticated = !prefs.accessToken().isNullOrBlank(),
            themePreference = prefs.themePreference,
            voiceRepliesEnabled = prefs.voiceRepliesEnabled
        )
    )
    val state: StateFlow<AppUiState> = _state.asStateFlow()

    init {
        voiceManager.initTts()
        if (_state.value.isAuthenticated) {
            refreshSessionProfile()
            loadHistory(null)
        }
    }

    fun completeOnboarding() {
        prefs.seenOnboarding = true
        _state.update { it.copy(onboardingDone = true) }
    }

    fun clearAuthError() = _state.update { it.copy(authError = null) }
    fun clearAnalyzeError() = _state.update { it.copy(analyzeError = null) }

    fun login(email: String, password: String) {
        viewModelScope.launch {
            _state.update { it.copy(authLoading = true, authError = null) }
            repo.login(email, password)
                .onSuccess { pair ->
                    applyUserSession(pair.user)
                    loadHistory(null)
                }
                .onFailure { err ->
                    _state.update { it.copy(authLoading = false, authError = err.message ?: "Sign in failed.") }
                }
        }
    }

    fun register(email: String, fullName: String, password: String) {
        viewModelScope.launch {
            _state.update { it.copy(authLoading = true, authError = null) }
            repo.register(email, fullName, password)
                .onSuccess { pair ->
                    applyUserSession(pair.user)
                    loadHistory(null)
                }
                .onFailure { err ->
                    _state.update { it.copy(authLoading = false, authError = err.message ?: "Registration failed.") }
                }
        }
    }

    private fun applyUserSession(user: UserDto) {
        prefs.themePreference = user.themePreference
        prefs.voiceRepliesEnabled = user.voiceResponsesEnabled
        _state.update {
            it.copy(
                authLoading = false,
                authError = null,
                isAuthenticated = true,
                user = user,
                themePreference = user.themePreference,
                voiceRepliesEnabled = user.voiceResponsesEnabled
            )
        }
    }

    private fun refreshSessionProfile() {
        viewModelScope.launch {
            repo.getMe()
                .onSuccess { applyUserSession(it) }
                .onFailure {
                    if (prefs.accessToken().isNullOrBlank()) {
                        _state.update { it.copy(isAuthenticated = false, user = null) }
                    }
                }
        }
    }

    fun analyzeCompressedImage(compressedUri: Uri, onComplete: () -> Unit) {
        viewModelScope.launch {
            _state.update {
                it.copy(
                    isAnalyzing = true,
                    analyzeStepLabel = "Extracting visible text (on-device OCR)…",
                    analyzeError = null
                )
            }
            val ocrText = ocrProcessor.extractText(getApplication(), compressedUri)

            _state.update { it.copy(analyzeStepLabel = "Uploading & analyzing with SnapSense AI…") }
            repo.uploadAndAnalyze(compressedUri, ocrText, getApplication())
                .onSuccess { detail ->
                    _state.update {
                        it.copy(
                            isAnalyzing = false,
                            analyzeStepLabel = "",
                            currentAnalysis = detail,
                            chatMessages = detail.messages,
                            chatSuggestions = detail.suggestedQuestions,
                            chatError = null
                        )
                    }
                    loadHistory(_state.value.historyCategory)
                    onComplete()
                }
                .onFailure { err ->
                    _state.update {
                        it.copy(
                            isAnalyzing = false,
                            analyzeStepLabel = "",
                            analyzeError = err.message ?: "Analysis failed. Check backend connection."
                        )
                    }
                }
        }
    }

    fun loadHistory(category: String?) {
        viewModelScope.launch {
            _state.update { it.copy(historyLoading = true, historyCategory = category, historyError = null) }
            repo.listAnalyses(category)
                .onSuccess { list ->
                    _state.update { it.copy(historyLoading = false, historyItems = list.items) }
                }
                .onFailure { err ->
                    _state.update { it.copy(historyLoading = false, historyError = err.message) }
                }
        }
    }

    fun openAnalysis(analysisId: String, onLoaded: () -> Unit) {
        viewModelScope.launch {
            repo.getAnalysis(analysisId)
                .onSuccess { detail ->
                    _state.update {
                        it.copy(
                            currentAnalysis = detail,
                            chatMessages = detail.messages,
                            chatSuggestions = detail.suggestedQuestions,
                            chatError = null
                        )
                    }
                    onLoaded()
                }
                .onFailure { err ->
                    _state.update { it.copy(historyError = err.message) }
                }
        }
    }

    fun askFollowup(question: String) {
        val analysisId = _state.value.currentAnalysis?.id ?: return
        viewModelScope.launch {
            _state.update { it.copy(isSendingChat = true, chatError = null) }
            repo.askQuestion(analysisId, question)
                .onSuccess { res ->
                    _state.update { current ->
                        current.copy(
                            isSendingChat = false,
                            chatMessages = current.chatMessages + listOf(res.userMessage, res.assistantMessage),
                            chatSuggestions = res.suggestedFollowups.ifEmpty { current.chatSuggestions }
                        )
                    }
                    if (_state.value.voiceRepliesEnabled) {
                        voiceManager.speak(res.assistantMessage.content)
                    }
                }
                .onFailure { err ->
                    _state.update { it.copy(isSendingChat = false, chatError = err.message) }
                }
        }
    }

    fun deleteAnalysis(analysisId: String, onDone: () -> Unit = {}) {
        viewModelScope.launch {
            repo.deleteAnalysis(analysisId).onSuccess {
                _state.update { current ->
                    current.copy(
                        historyItems = current.historyItems.filterNot { it.id == analysisId },
                        currentAnalysis = if (current.currentAnalysis?.id == analysisId) null else current.currentAnalysis
                    )
                }
                onDone()
            }
        }
    }

    fun clearAllHistory() {
        viewModelScope.launch {
            repo.clearAllAnalyses().onSuccess {
                _state.update { it.copy(historyItems = emptyList(), currentAnalysis = null, chatMessages = emptyList()) }
            }
        }
    }

    fun updateTheme(theme: String) {
        prefs.themePreference = theme
        _state.update { it.copy(themePreference = theme) }
        viewModelScope.launch { repo.updateProfile(theme = theme) }
    }

    fun updateVoiceReplies(enabled: Boolean) {
        prefs.voiceRepliesEnabled = enabled
        _state.update { it.copy(voiceRepliesEnabled = enabled) }
        viewModelScope.launch { repo.updateProfile(voiceReplies = enabled) }
    }

    fun logout() {
        viewModelScope.launch {
            repo.logout()
            _state.value = AppUiState(
                onboardingDone = true,
                isAuthenticated = false,
                themePreference = prefs.themePreference,
                voiceRepliesEnabled = prefs.voiceRepliesEnabled
            )
        }
    }

    fun deleteAccount() {
        viewModelScope.launch {
            repo.deleteAccount().onSuccess {
                _state.value = AppUiState(onboardingDone = true, isAuthenticated = false)
            }
        }
    }

    override fun onCleared() {
        voiceManager.release()
        super.onCleared()
    }
}
