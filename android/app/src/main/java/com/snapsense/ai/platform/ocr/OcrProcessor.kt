package com.snapsense.ai.platform.ocr

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

class OcrProcessor {
    private val client by lazy {
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    }

    suspend fun extractText(context: Context, imageUri: Uri): String {
        val image = runCatching { InputImage.fromFilePath(context, imageUri) }
            .getOrElse { return "" }

        return suspendCancellableCoroutine { cont ->
            client.process(image)
                .addOnSuccessListener { result ->
                    val formatted = result.textBlocks.joinToString("\n\n") { block ->
                        block.lines.joinToString("\n") { line -> line.text }
                    }.trim()
                    if (cont.isActive) cont.resume(formatted)
                }
                .addOnFailureListener {
                    if (cont.isActive) cont.resume("")
                }
        }
    }
}
