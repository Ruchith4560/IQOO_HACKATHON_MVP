package com.snapsense.ai

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.snapsense.ai.ui.MainViewModel
import com.snapsense.ai.ui.navigation.SnapSenseNavHost
import com.snapsense.ai.ui.theme.SnapSenseTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val mainViewModel: MainViewModel = viewModel()
            val appState by mainViewModel.state.collectAsStateWithLifecycle()
            val darkTheme = when (appState.themePreference) {
                "dark" -> true
                "light" -> false
                else -> isSystemInDarkTheme()
            }
            SnapSenseTheme(darkTheme = darkTheme) {
                SnapSenseNavHost(mainViewModel = mainViewModel)
            }
        }
    }
}
