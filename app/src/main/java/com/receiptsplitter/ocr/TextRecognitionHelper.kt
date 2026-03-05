package com.receiptsplitter.ocr

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.content.Context
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.receiptsplitter.data.model.ReceiptData
import com.receiptsplitter.data.model.ReceiptItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

class TextRecognitionHelper {

    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.Builder().build())

    suspend fun recognizeTextFromUri(context: Context, uri: Uri): ReceiptData {
        val bitmap = withContext(Dispatchers.IO) {
            // For file:// URIs, decode directly from file path (more reliable)
            // For content:// URIs, use ContentResolver
            val filePath = if (uri.scheme == "file") uri.path else null

            // First, get image dimensions without loading full bitmap
            val options = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            if (filePath != null) {
                BitmapFactory.decodeFile(filePath, options)
            } else {
                context.contentResolver.openInputStream(uri)?.use { stream ->
                    BitmapFactory.decodeStream(stream, null, options)
                }
            }

            // Calculate sample size to avoid OOM (target max 2048px)
            val maxDimension = maxOf(options.outWidth, options.outHeight)
            val sampleSize = if (maxDimension > 2048) {
                var sample = 1
                while (maxDimension / sample > 2048) {
                    sample *= 2
                }
                sample
            } else {
                1
            }

            // Decode the bitmap with subsampling
            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = sampleSize
            }
            val result = if (filePath != null) {
                BitmapFactory.decodeFile(filePath, decodeOptions)
            } else {
                context.contentResolver.openInputStream(uri)?.use { stream ->
                    BitmapFactory.decodeStream(stream, null, decodeOptions)
                }
            }
            result ?: throw IllegalStateException("Could not decode image from URI")
        }

        val image = InputImage.fromBitmap(bitmap, 0)
        return processImage(image)
    }

    suspend fun recognizeTextFromFile(file: File): ReceiptData {
        val bitmap = withContext(Dispatchers.IO) {
            val filePath = file.absolutePath

            // First, get image dimensions without loading full bitmap
            val options = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            BitmapFactory.decodeFile(filePath, options)

            // Calculate sample size to avoid OOM (target max 2048px)
            val maxDimension = maxOf(options.outWidth, options.outHeight)
            val sampleSize = if (maxDimension > 2048) {
                var sample = 1
                while (maxDimension / sample > 2048) {
                    sample *= 2
                }
                sample
            } else {
                1
            }

            // Decode the bitmap with subsampling
            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = sampleSize
            }
            BitmapFactory.decodeFile(filePath, decodeOptions)
                ?: throw IllegalStateException("Could not decode image file: ${file.name}")
        }

        val image = InputImage.fromBitmap(bitmap, 0)
        return processImage(image)
    }

    suspend fun recognizeTextFromBitmap(bitmap: Bitmap): ReceiptData {
        val image = InputImage.fromBitmap(bitmap, 0)
        return processImage(image)
    }

    private suspend fun processImage(image: InputImage): ReceiptData {
        val text = suspendCancellableCoroutine { continuation ->
            recognizer.process(image)
                .addOnSuccessListener { visionText ->
                    continuation.resume(visionText)
                }
                .addOnFailureListener { e ->
                    continuation.resumeWithException(e)
                }
        }

        return parseReceiptText(text.text)
    }

    fun parseReceiptText(rawText: String): ReceiptData {
        val lines = rawText.lines().filter { it.isNotBlank() }
        val items = mutableListOf<ReceiptItem>()
        var tax = 0.0
        var total = 0.0
        var subtotal = 0.0
        var itemId = 0

        // Regex patterns for price detection
        val pricePattern = Regex("""(\$?\d+[.,]\d{2})""")
        val taxPattern = Regex("""(?i)(tax|hst|gst|pst|vat)\s*:?\s*\$?(\d+[.,]\d{2})""")
        val totalPattern = Regex("""(?i)(total|amount\s*due|balance)\s*:?\s*\$?(\d+[.,]\d{2})""")
        val subtotalPattern = Regex("""(?i)(subtotal|sub\s*total|sub-total)\s*:?\s*\$?(\d+[.,]\d{2})""")
        val tipPattern = Regex("""(?i)(tip|gratuity)\s*:?\s*\$?(\d+[.,]\d{2})""")

        // Lines to skip (common receipt headers/footers)
        val skipPatterns = listOf(
            Regex("""(?i)(thank\s*you|welcome|visa|mastercard|debit|credit|change|cash|card\s*#|auth|merchant|terminal|date|time|server|table|check|order|guest|receipt|store|phone|address|\d{3}[-.]?\d{3}[-.]?\d{4})""")
        )

        for (line in lines) {
            val trimmedLine = line.trim()

            // Check for subtotal
            val subtotalMatch = subtotalPattern.find(trimmedLine)
            if (subtotalMatch != null) {
                subtotal = parsePrice(subtotalMatch.groupValues[2])
                continue
            }

            // Check for tax
            val taxMatch = taxPattern.find(trimmedLine)
            if (taxMatch != null) {
                tax = parsePrice(taxMatch.groupValues[2])
                continue
            }

            // Check for total
            val totalMatch = totalPattern.find(trimmedLine)
            if (totalMatch != null) {
                total = parsePrice(totalMatch.groupValues[2])
                continue
            }

            // Check for tip line (skip it - user will set tip manually)
            if (tipPattern.containsMatchIn(trimmedLine)) {
                continue
            }

            // Skip known non-item lines
            if (skipPatterns.any { it.containsMatchIn(trimmedLine) }) {
                continue
            }

            // Try to extract item with price
            val priceMatch = pricePattern.findAll(trimmedLine).lastOrNull()
            if (priceMatch != null) {
                val price = parsePrice(priceMatch.value)
                if (price > 0 && price < 10000) { // Reasonable item price range
                    val itemName = trimmedLine
                        .substring(0, priceMatch.range.first)
                        .replace(Regex("""^\d+\s*[xX]?\s*"""), "") // Remove leading quantity
                        .replace(Regex("""[\$]"""), "")
                        .trim()

                    if (itemName.isNotBlank() && itemName.length > 1) {
                        items.add(
                            ReceiptItem(
                                id = itemId++,
                                name = itemName,
                                price = price
                            )
                        )
                    }
                }
            }
        }

        // Calculate subtotal from items if not found on receipt
        if (subtotal == 0.0 && items.isNotEmpty()) {
            subtotal = items.sumOf { it.price * it.quantity }
        }

        return ReceiptData(
            items = items,
            subtotal = subtotal,
            tax = tax,
            total = total
        )
    }

    private fun parsePrice(priceStr: String): Double {
        return priceStr
            .replace("$", "")
            .replace(",", ".")
            .toDoubleOrNull() ?: 0.0
    }

    fun close() {
        recognizer.close()
    }
}
