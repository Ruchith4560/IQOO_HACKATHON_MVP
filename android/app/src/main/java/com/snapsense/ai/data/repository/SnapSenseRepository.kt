package com.snapsense.ai.data.repository

import android.content.Context
import android.net.Uri
import com.snapsense.ai.data.local.AppPrefs
import com.snapsense.ai.data.remote.AnalysisDetailDto
import com.snapsense.ai.data.remote.AnalysisListDto
import com.snapsense.ai.data.remote.AskQuestionBody
import com.snapsense.ai.data.remote.AskQuestionResponseDto
import com.snapsense.ai.data.remote.LoginBody
import com.snapsense.ai.data.remote.LogoutBody
import com.snapsense.ai.data.remote.RefreshBody
import com.snapsense.ai.data.remote.RegisterBody
import com.snapsense.ai.data.remote.SnapSenseApi
import com.snapsense.ai.data.remote.TokenPairDto
import com.snapsense.ai.data.remote.UpdateAnalysisBody
import com.snapsense.ai.data.remote.UpdateProfileBody
import com.snapsense.ai.data.remote.UserDto
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.MultipartBody
import okhttp3.RequestBody.Companion.asRequestBody
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import retrofit2.Response
import java.io.File

class SnapSenseRepository(
    private val api: SnapSenseApi,
    private val prefs: AppPrefs
) {
    private fun extractError(response: Response<*>): String {
        val raw = runCatching { response.errorBody()?.string() }.getOrNull()
        val parsed = runCatching {
            if (!raw.isNullOrBlank()) JSONObject(raw).optString("detail") else ""
        }.getOrNull()
        return when {
            !parsed.isNullOrBlank() -> parsed
            response.code() == 401 -> "Session expired. Please sign in again."
            response.code() == 413 -> "Image is too large. Please try another photo."
            response.code() == 429 -> "Too many requests. Please wait a moment."
            else -> "Request failed (HTTP ${response.code()})."
        }
    }

    private suspend fun <T> execute(call: suspend () -> Response<T>): Result<T> {
        return runCatching {
            var response = call()
            // Attempt one silent refresh-token rotation if access token expired.
            if (response.code() == 401 && !prefs.refreshToken().isNullOrBlank()) {
                val refreshed = tryRefresh()
                if (refreshed) {
                    response = call()
                }
            }
            if (response.isSuccessful) {
                @Suppress("UNCHECKED_CAST")
                response.body() ?: (Unit as T)
            } else {
                throw IllegalStateException(extractError(response))
            }
        }
    }

    private suspend fun tryRefresh(): Boolean {
        val refreshToken = prefs.refreshToken() ?: return false
        return runCatching {
            val res = api.refresh(RefreshBody(refreshToken))
            if (res.isSuccessful && res.body() != null) {
                val pair = res.body()!!
                prefs.saveSession(pair.accessToken, pair.refreshToken)
                true
            } else {
                prefs.clearSession()
                false
            }
        }.getOrDefault(false)
    }

    suspend fun register(email: String, name: String, password: String): Result<TokenPairDto> =
        runCatching {
            val res = api.register(RegisterBody(email.trim(), name.trim(), password))
            if (res.isSuccessful && res.body() != null) {
                val pair = res.body()!!
                prefs.saveSession(pair.accessToken, pair.refreshToken)
                pair
            } else {
                throw IllegalStateException(extractError(res))
            }
        }

    suspend fun login(email: String, password: String): Result<TokenPairDto> =
        runCatching {
            val res = api.login(LoginBody(email.trim(), password))
            if (res.isSuccessful && res.body() != null) {
                val pair = res.body()!!
                prefs.saveSession(pair.accessToken, pair.refreshToken)
                pair
            } else {
                throw IllegalStateException(extractError(res))
            }
        }

    suspend fun logout() {
        runCatching { api.logout(LogoutBody(prefs.refreshToken())) }
        prefs.clearSession()
    }

    suspend fun getMe(): Result<UserDto> = execute { api.getMe() }

    suspend fun updateProfile(
        fullName: String? = null,
        voiceReplies: Boolean? = null,
        theme: String? = null
    ): Result<UserDto> = execute {
        api.updateMe(UpdateProfileBody(fullName, voiceReplies, theme))
    }

    suspend fun deleteAccount(): Result<Unit> = execute { api.deleteMe() }.onSuccess {
        prefs.clearSession()
    }

    suspend fun uploadAndAnalyze(imageUri: Uri, ocrText: String, context: Context): Result<AnalysisDetailDto> {
        val file = imageUri.path?.let { File(it) }
            ?: return Result.failure(IllegalStateException("Compressed image file not found."))
        if (!file.exists()) {
            return Result.failure(IllegalStateException("Compressed image file missing. Please retake."))
        }
        val filePart = MultipartBody.Part.createFormData(
            "image",
            file.name,
            file.asRequestBody("image/jpeg".toMediaType())
        )
        val ocrBody = ocrText.toRequestBody("text/plain".toMediaType())
        return execute { api.createAnalysis(filePart, ocrBody) }
    }

    suspend fun listAnalyses(category: String? = null): Result<AnalysisListDto> =
        execute { api.listAnalyses(limit = 50, offset = 0, category = category) }

    suspend fun getAnalysis(id: String): Result<AnalysisDetailDto> =
        execute { api.getAnalysis(id) }

    suspend fun renameAnalysis(id: String, title: String): Result<AnalysisDetailDto> =
        execute { api.updateAnalysis(id, UpdateAnalysisBody(title = title)) }

    suspend fun deleteAnalysis(id: String): Result<Unit> =
        execute { api.deleteAnalysis(id) }

    suspend fun clearAllAnalyses(): Result<Unit> =
        execute { api.clearAllAnalyses() }

    suspend fun askQuestion(analysisId: String, question: String): Result<AskQuestionResponseDto> =
        execute { api.askQuestion(analysisId, AskQuestionBody(question)) }
}
