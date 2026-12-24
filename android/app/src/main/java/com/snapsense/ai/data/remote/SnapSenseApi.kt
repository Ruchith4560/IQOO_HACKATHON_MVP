package com.snapsense.ai.data.remote

import okhttp3.MultipartBody
import okhttp3.RequestBody
import retrofit2.Response
import retrofit2.http.Body
import retrofit2.http.DELETE
import retrofit2.http.GET
import retrofit2.http.Multipart
import retrofit2.http.PATCH
import retrofit2.http.POST
import retrofit2.http.Part
import retrofit2.http.Path
import retrofit2.http.Query

interface SnapSenseApi {

    @POST("api/v1/auth/register")
    suspend fun register(@Body body: RegisterBody): Response<TokenPairDto>

    @POST("api/v1/auth/login")
    suspend fun login(@Body body: LoginBody): Response<TokenPairDto>

    @POST("api/v1/auth/refresh")
    suspend fun refresh(@Body body: RefreshBody): Response<TokenPairDto>

    @POST("api/v1/auth/logout")
    suspend fun logout(@Body body: LogoutBody): Response<Unit>

    @GET("api/v1/users/me")
    suspend fun getMe(): Response<UserDto>

    @PATCH("api/v1/users/me")
    suspend fun updateMe(@Body body: UpdateProfileBody): Response<UserDto>

    @DELETE("api/v1/users/me")
    suspend fun deleteMe(): Response<Unit>

    @Multipart
    @POST("api/v1/analyses")
    suspend fun createAnalysis(
        @Part image: MultipartBody.Part,
        @Part("ocr_text") ocrText: RequestBody
    ): Response<AnalysisDetailDto>

    @GET("api/v1/analyses")
    suspend fun listAnalyses(
        @Query("limit") limit: Int = 20,
        @Query("offset") offset: Int = 0,
        @Query("category") category: String? = null
    ): Response<AnalysisListDto>

    @GET("api/v1/analyses/{id}")
    suspend fun getAnalysis(@Path("id") id: String): Response<AnalysisDetailDto>

    @PATCH("api/v1/analyses/{id}")
    suspend fun updateAnalysis(
        @Path("id") id: String,
        @Body body: UpdateAnalysisBody
    ): Response<AnalysisDetailDto>

    @DELETE("api/v1/analyses/{id}")
    suspend fun deleteAnalysis(@Path("id") id: String): Response<Unit>

    @DELETE("api/v1/analyses")
    suspend fun clearAllAnalyses(): Response<Unit>

    @GET("api/v1/analyses/{id}/messages")
    suspend fun getMessages(@Path("id") id: String): Response<List<ChatMessageDto>>

    @POST("api/v1/analyses/{id}/messages")
    suspend fun askQuestion(
        @Path("id") id: String,
        @Body body: AskQuestionBody
    ): Response<AskQuestionResponseDto>
}
