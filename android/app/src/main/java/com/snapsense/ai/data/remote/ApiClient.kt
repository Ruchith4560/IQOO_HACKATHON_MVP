package com.snapsense.ai.data.remote

import android.content.Context
import coil.ImageLoader
import com.snapsense.ai.BuildConfig
import com.snapsense.ai.data.local.AppPrefs
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.util.concurrent.TimeUnit

object ApiClient {
    private fun normalizedBaseUrl(): String {
        val raw = BuildConfig.API_BASE_URL.trim()
        return if (raw.endsWith("/")) raw else "$raw/"
    }

    fun absoluteUrl(relativePath: String): String {
        val base = BuildConfig.API_BASE_URL.trimEnd('/')
        return if (relativePath.startsWith("http")) relativePath else "$base$relativePath"
    }

    private fun buildOkHttp(prefs: AppPrefs): OkHttpClient {
        val authInterceptor = Interceptor { chain ->
            val token = prefs.accessToken()
            val req = if (!token.isNullOrBlank()) {
                chain.request().newBuilder()
                    .header("Authorization", "Bearer $token")
                    .build()
            } else {
                chain.request()
            }
            chain.proceed(req)
        }
        return OkHttpClient.Builder()
            .addInterceptor(authInterceptor)
            .connectTimeout(20, TimeUnit.SECONDS)
            .readTimeout(45, TimeUnit.SECONDS)
            .writeTimeout(45, TimeUnit.SECONDS)
            .build()
    }

    fun createApi(prefs: AppPrefs): SnapSenseApi {
        return Retrofit.Builder()
            .baseUrl(normalizedBaseUrl())
            .client(buildOkHttp(prefs))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(SnapSenseApi::class.java)
    }

    /**
     * Authenticated Coil ImageLoader so private image endpoints receive the Bearer JWT.
     */
    fun createAuthenticatedImageLoader(context: Context, prefs: AppPrefs): ImageLoader {
        return ImageLoader.Builder(context.applicationContext)
            .okHttpClient(buildOkHttp(prefs))
            .crossfade(true)
            .build()
    }
}
