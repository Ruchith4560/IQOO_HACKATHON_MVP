package com.snapsense.ai.ui.screens.capture

import android.content.Context
import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.snapsense.ai.platform.camera.CompressedImage
import com.snapsense.ai.platform.camera.ImageCompressor
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

/**
 * Immutable UI state shared across Home -> Camera -> Preview.
 */
data class CaptureUiState(
    val sourceUri: Uri? = null,
    val compressedImage: CompressedImage? = null,
    val isCompressing: Boolean = false,
    val errorMessage: String? = null
)

class CaptureViewModel(
    private val imageCompressor: ImageCompressor = ImageCompressor()
) : ViewModel() {

    private val _uiState = MutableStateFlow(CaptureUiState())
    val uiState: StateFlow<CaptureUiState> = _uiState.asStateFlow()

    /**
     * Called when the user captures a photo with CameraX or picks one from the gallery.
     * Immediately triggers safe validation + compression on a background dispatcher.
     */
    fun onImageSelected(context: Context, uri: Uri) {
        val appContext = context.applicationContext
        val previousCompressed = _uiState.value.compressedImage?.uri
        if (previousCompressed != null && previousCompressed != uri) {
            imageCompressor.deleteTempFile(previousCompressed)
        }

        _uiState.update {
            CaptureUiState(
                sourceUri = uri,
                compressedImage = null,
                isCompressing = true,
                errorMessage = null
            )
        }

        viewModelScope.launch {
            imageCompressor.compress(appContext, uri)
                .onSuccess { result ->
                    _uiState.update { current ->
                        current.copy(
                            compressedImage = result,
                            isCompressing = false,
                            errorMessage = null
                        )
                    }
                }
                .onFailure { error ->
                    _uiState.update { current ->
                        current.copy(
                            compressedImage = null,
                            isCompressing = false,
                            errorMessage = error.message ?: "Could not prepare this image. Please try another photo."
                        )
                    }
                }
        }
    }

    fun retryCompression(context: Context) {
        val uri = _uiState.value.sourceUri ?: return
        onImageSelected(context, uri)
    }

    fun clearSelection() {
        imageCompressor.deleteTempFile(_uiState.value.compressedImage?.uri)
        imageCompressor.deleteTempFile(_uiState.value.sourceUri)
        _uiState.value = CaptureUiState()
    }

    override fun onCleared() {
        imageCompressor.deleteTempFile(_uiState.value.compressedImage?.uri)
        super.onCleared()
    }
}
