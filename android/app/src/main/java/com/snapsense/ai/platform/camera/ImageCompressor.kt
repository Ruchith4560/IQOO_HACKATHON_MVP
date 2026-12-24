package com.snapsense.ai.platform.camera

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import androidx.exifinterface.media.ExifInterface
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Metadata for an image that has been validated, EXIF-rotated, resized,
 * and JPEG-compressed into the app's private cache directory.
 */
data class CompressedImage(
    val uri: Uri,
    val originalBytes: Long,
    val compressedBytes: Long,
    val width: Int,
    val height: Int,
    val jpegQuality: Int
)

/**
 * Prepares camera captures and gallery selections for safe, fast uploads.
 *
 * Why this exists:
 * - Modern phone photos are often 4–12 MB (4000+ px wide), which wastes
 *   mobile bandwidth, slows down AI vision calls, and risks OutOfMemoryError.
 * - Re-encoding to JPEG strips EXIF GPS/location metadata for privacy.
 */
class ImageCompressor(
    private val maxDimensionPx: Int = 1280,
    private val targetMaxBytes: Int = 600 * 1024, // 600 KB target
    private val minQuality: Int = 35
) {
    private val allowedMimeTypes = setOf("image/jpeg", "image/png", "image/webp")

    suspend fun compress(context: Context, sourceUri: Uri): Result<CompressedImage> =
        withContext(Dispatchers.IO) {
            runCatching {
                val resolver = context.contentResolver

                // 1. Validate MIME type when provided by ContentResolver.
                // (App-local file:// URIs created by CameraX may return null here.)
                val mimeType = resolver.getType(sourceUri)
                if (mimeType != null && mimeType !in allowedMimeTypes) {
                    throw IllegalArgumentException(
                        "Unsupported image format ($mimeType). Please select a JPEG, PNG, or WebP photo."
                    )
                }

                // 2. Measure original file size for honest UI feedback.
                val originalBytes = measureBytes(context, sourceUri)
                if (originalBytes == 0L) {
                    throw IllegalArgumentException("The selected image is empty.")
                }

                // 3. Read image dimensions ONLY (zero pixel memory allocated yet).
                val boundsOptions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                resolver.openInputStream(sourceUri)?.use { stream ->
                    BitmapFactory.decodeStream(stream, null, boundsOptions)
                } ?: throw IllegalStateException("Could not open the selected image.")

                if (boundsOptions.outWidth <= 0 || boundsOptions.outHeight <= 0) {
                    throw IllegalArgumentException("The selected file is not a valid image.")
                }

                // 4. Decode using power-of-2 subsampling to prevent OutOfMemoryError.
                val decodeOptions = BitmapFactory.Options().apply {
                    inSampleSize = calculateInSampleSize(
                        width = boundsOptions.outWidth,
                        height = boundsOptions.outHeight,
                        reqMaxDimension = maxDimensionPx
                    )
                }
                val rawBitmap = resolver.openInputStream(sourceUri)?.use { stream ->
                    BitmapFactory.decodeStream(stream, null, decodeOptions)
                } ?: throw IllegalStateException("Failed to decode image.")

                // 5. Fix sideways photos using EXIF orientation tags.
                val rotationDegrees = readExifRotationDegrees(context, sourceUri)
                val orientedBitmap = rotateIfNeeded(rawBitmap, rotationDegrees)
                if (orientedBitmap !== rawBitmap) rawBitmap.recycle()

                // 6. Scale cleanly so longest edge <= maxDimensionPx.
                val finalBitmap = scaleDownIfNeeded(orientedBitmap, maxDimensionPx)
                if (finalBitmap !== orientedBitmap) orientedBitmap.recycle()

                // 7. Iteratively compress to JPEG until <= targetMaxBytes (or floor).
                val outputStream = ByteArrayOutputStream()
                var quality = 85
                do {
                    outputStream.reset()
                    finalBitmap.compress(Bitmap.CompressFormat.JPEG, quality, outputStream)
                    if (outputStream.size() <= targetMaxBytes || quality <= minQuality) break
                    quality -= 10
                } while (true)

                val outBytes = outputStream.toByteArray()
                val width = finalBitmap.width
                val height = finalBitmap.height
                finalBitmap.recycle()

                // 8. Save inside private cacheDir (no storage permission needed).
                val outFile = File(context.cacheDir, "snapsense_ready_${System.currentTimeMillis()}.jpg")
                FileOutputStream(outFile).use { fos -> fos.write(outBytes) }

                CompressedImage(
                    uri = Uri.fromFile(outFile),
                    originalBytes = originalBytes,
                    compressedBytes = outBytes.size.toLong(),
                    width = width,
                    height = height,
                    jpegQuality = quality
                )
            }
        }

    fun deleteTempFile(uri: Uri?) {
        if (uri?.scheme == "file") {
            uri.path?.let { path ->
                val file = File(path)
                if (file.exists()) file.delete()
            }
        }
    }

    private fun measureBytes(context: Context, uri: Uri): Long {
        val resolver = context.contentResolver
        resolver.openAssetFileDescriptor(uri, "r")?.use { afd ->
            if (afd.length >= 0L) return afd.length
        }
        return resolver.openInputStream(uri)?.use { input ->
            val buffer = ByteArray(8 * 1024)
            var total = 0L
            while (true) {
                val read = input.read(buffer)
                if (read == -1) break
                total += read
            }
            total
        } ?: -1L
    }

    private fun calculateInSampleSize(width: Int, height: Int, reqMaxDimension: Int): Int {
        var inSampleSize = 1
        val largestSide = max(width, height)
        while ((largestSide / inSampleSize) > reqMaxDimension * 2) {
            inSampleSize *= 2
        }
        return inSampleSize
    }

    private fun readExifRotationDegrees(context: Context, uri: Uri): Float {
        return runCatching {
            context.contentResolver.openInputStream(uri)?.use { stream ->
                when (ExifInterface(stream).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL
                )) {
                    ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                    ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                    ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                    else -> 0f
                }
            } ?: 0f
        }.getOrDefault(0f)
    }

    private fun rotateIfNeeded(bitmap: Bitmap, degrees: Float): Bitmap {
        if (degrees == 0f) return bitmap
        val matrix = Matrix().apply { postRotate(degrees) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun scaleDownIfNeeded(bitmap: Bitmap, maxDim: Int): Bitmap {
        val largestSide = max(bitmap.width, bitmap.height)
        if (largestSide <= maxDim) return bitmap
        val scale = maxDim.toFloat() / largestSide.toFloat()
        val targetW = (bitmap.width * scale).roundToInt().coerceAtLeast(1)
        val targetH = (bitmap.height * scale).roundToInt().coerceAtLeast(1)
        return Bitmap.createScaledBitmap(bitmap, targetW, targetH, true)
    }
}
