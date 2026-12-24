package com.snapsense.ai.data.local

import android.content.Context

class AppPrefs(context: Context) {
    private val store = context.applicationContext.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    fun saveSession(access: String, refresh: String) {
        store.edit().putString(K_ACCESS, access).putString(K_REFRESH, refresh).apply()
    }

    fun accessToken(): String? = store.getString(K_ACCESS, null)
    fun refreshToken(): String? = store.getString(K_REFRESH, null)

    fun clearSession() {
        store.edit().remove(K_ACCESS).remove(K_REFRESH).apply()
    }

    var themePreference: String
        get() = store.getString(K_THEME, "system") ?: "system"
        set(value) = store.edit().putString(K_THEME, value).apply()

    var voiceRepliesEnabled: Boolean
        get() = store.getBoolean(K_VOICE, false)
        set(value) = store.edit().putBoolean(K_VOICE, value).apply()

    var seenOnboarding: Boolean
        get() = store.getBoolean(K_ONBOARDING, false)
        set(value) = store.edit().putBoolean(K_ONBOARDING, value).apply()

    private companion object {
        const val FILE_NAME = "snapsense_local_state"
        const val K_ACCESS = "session_access"
        const val K_REFRESH = "session_refresh"
        const val K_THEME = "theme_pref"
        const val K_VOICE = "voice_pref"
        const val K_ONBOARDING = "onboarding_seen"
    }
}
