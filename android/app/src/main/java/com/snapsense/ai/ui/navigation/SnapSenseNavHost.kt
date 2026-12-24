package com.snapsense.ai.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import com.snapsense.ai.ui.MainViewModel
import com.snapsense.ai.ui.screens.analysis.AnalysisResultScreen
import com.snapsense.ai.ui.screens.auth.AuthScreen
import com.snapsense.ai.ui.screens.camera.CameraScreen
import com.snapsense.ai.ui.screens.capture.CaptureViewModel
import com.snapsense.ai.ui.screens.chat.ChatScreen
import com.snapsense.ai.ui.screens.history.HistoryScreen
import com.snapsense.ai.ui.screens.home.HomeScreen
import com.snapsense.ai.ui.screens.onboarding.OnboardingScreen
import com.snapsense.ai.ui.screens.preview.PreviewScreen
import com.snapsense.ai.ui.screens.settings.SettingsScreen

object Routes {
    const val ONBOARDING = "onboarding"
    const val AUTH = "auth"
    const val HOME = "home"
    const val CAMERA = "camera"
    const val PREVIEW = "preview"
    const val RESULT = "result"
    const val CHAT = "chat"
    const val HISTORY = "history"
    const val SETTINGS = "settings"
}

@Composable
fun SnapSenseNavHost(
    mainViewModel: MainViewModel,
    captureViewModel: CaptureViewModel = viewModel()
) {
    val navController = rememberNavController()
    val context = LocalContext.current
    val appState by mainViewModel.state.collectAsStateWithLifecycle()
    val captureState by captureViewModel.uiState.collectAsStateWithLifecycle()

    val startRoute = when {
        !appState.onboardingDone -> Routes.ONBOARDING
        !appState.isAuthenticated -> Routes.AUTH
        else -> Routes.HOME
    }

    NavHost(
        navController = navController,
        startDestination = startRoute
    ) {
        composable(Routes.ONBOARDING) {
            OnboardingScreen(
                onContinueClick = {
                    mainViewModel.completeOnboarding()
                    val next = if (appState.isAuthenticated) Routes.HOME else Routes.AUTH
                    navController.navigate(next) {
                        popUpTo(Routes.ONBOARDING) { inclusive = true }
                    }
                }
            )
        }

        composable(Routes.AUTH) {
            AuthScreen(
                isLoading = appState.authLoading,
                errorMessage = appState.authError,
                onLogin = mainViewModel::login,
                onRegister = mainViewModel::register,
                onClearError = mainViewModel::clearAuthError
            )
            LaunchedEffect(appState.isAuthenticated) {
                if (appState.isAuthenticated) {
                    navController.navigate(Routes.HOME) {
                        popUpTo(Routes.AUTH) { inclusive = true }
                    }
                }
            }
        }

        composable(Routes.HOME) {
            HomeScreen(
                userName = appState.user?.fullName,
                recentItems = appState.historyItems,
                imageLoader = mainViewModel.imageLoader,
                onScanNowClick = { navController.navigate(Routes.CAMERA) },
                onGalleryImagePicked = { uri ->
                    mainViewModel.clearAnalyzeError()
                    captureViewModel.onImageSelected(context, uri)
                    navController.navigate(Routes.PREVIEW)
                },
                onOpenHistory = {
                    mainViewModel.loadHistory(appState.historyCategory)
                    navController.navigate(Routes.HISTORY)
                },
                onOpenSettings = { navController.navigate(Routes.SETTINGS) },
                onOpenAnalysis = { id ->
                    mainViewModel.openAnalysis(id) { navController.navigate(Routes.RESULT) }
                }
            )
        }

        composable(Routes.CAMERA) {
            CameraScreen(
                onBackClick = { navController.popBackStack() },
                onImageCaptured = { uri ->
                    mainViewModel.clearAnalyzeError()
                    captureViewModel.onImageSelected(context, uri)
                    navController.navigate(Routes.PREVIEW)
                }
            )
        }

        composable(Routes.PREVIEW) {
            PreviewScreen(
                uiState = captureState,
                isAnalyzing = appState.isAnalyzing,
                analyzeStepLabel = appState.analyzeStepLabel,
                analyzeError = appState.analyzeError,
                onBackClick = {
                    captureViewModel.clearSelection()
                    navController.popBackStack(Routes.HOME, inclusive = false)
                },
                onRetakeClick = {
                    captureViewModel.clearSelection()
                    mainViewModel.clearAnalyzeError()
                    navController.navigate(Routes.CAMERA) {
                        popUpTo(Routes.HOME) { inclusive = false }
                    }
                },
                onRetryCompression = { captureViewModel.retryCompression(context) },
                onAnalyzeClick = {
                    val readyUri = captureState.compressedImage?.uri ?: return@PreviewScreen
                    mainViewModel.analyzeCompressedImage(readyUri) {
                        captureViewModel.clearSelection()
                        navController.navigate(Routes.RESULT) {
                            popUpTo(Routes.HOME) { inclusive = false }
                        }
                    }
                }
            )
        }

        composable(Routes.RESULT) {
            val detail = appState.currentAnalysis
            if (detail != null) {
                AnalysisResultScreen(
                    analysis = detail,
                    imageLoader = mainViewModel.imageLoader,
                    onBackClick = { navController.popBackStack() },
                    onAskAiClick = { navController.navigate(Routes.CHAT) },
                    onSpeakText = { mainViewModel.voiceManager.speak(it) },
                    onDeleteClick = {
                        mainViewModel.deleteAnalysis(detail.id) {
                            navController.popBackStack(Routes.HOME, inclusive = false)
                        }
                    }
                )
            }
        }

        composable(Routes.CHAT) {
            val detail = appState.currentAnalysis
            if (detail != null) {
                ChatScreen(
                    title = detail.title,
                    messages = appState.chatMessages,
                    suggestions = appState.chatSuggestions,
                    isSending = appState.isSendingChat,
                    errorMessage = appState.chatError,
                    voiceManager = mainViewModel.voiceManager,
                    onBackClick = { navController.popBackStack() },
                    onSendQuestion = mainViewModel::askFollowup
                )
            }
        }

        composable(Routes.HISTORY) {
            HistoryScreen(
                items = appState.historyItems,
                selectedCategory = appState.historyCategory,
                isLoading = appState.historyLoading,
                errorMessage = appState.historyError,
                imageLoader = mainViewModel.imageLoader,
                onBackClick = { navController.popBackStack() },
                onCategorySelected = mainViewModel::loadHistory,
                onOpenAnalysis = { id ->
                    mainViewModel.openAnalysis(id) { navController.navigate(Routes.RESULT) }
                },
                onDeleteAnalysis = { id -> mainViewModel.deleteAnalysis(id) },
                onClearAll = mainViewModel::clearAllHistory
            )
        }

        composable(Routes.SETTINGS) {
            SettingsScreen(
                user = appState.user,
                themePreference = appState.themePreference,
                voiceEnabled = appState.voiceRepliesEnabled,
                onBackClick = { navController.popBackStack() },
                onThemeChanged = mainViewModel::updateTheme,
                onVoiceChanged = mainViewModel::updateVoiceReplies,
                onClearHistory = mainViewModel::clearAllHistory,
                onLogout = {
                    mainViewModel.logout()
                    navController.navigate(Routes.AUTH) {
                        popUpTo(0) { inclusive = true }
                    }
                },
                onDeleteAccount = {
                    mainViewModel.deleteAccount()
                    navController.navigate(Routes.AUTH) {
                        popUpTo(0) { inclusive = true }
                    }
                }
            )
        }
    }
}
