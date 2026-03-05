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

        // Price pattern: dollar sign followed by digits, or digits with exactly 2 decimal places
        // Excludes percentages (e.g., "18.00%")
        val pricePattern = Regex("""\$\s*(\d+[.,]\d{2})\b(?!%)""")
        // Fallback: number with 2 decimals not followed by % (for lines without $)
        val pricePatternNoDollar = Regex("""(?<!\d)(\d+[.,]\d{2})\b(?!%)""")

        val taxPattern = Regex("""(?i)^\s*tax\s*:?\s*\$?\s*(\d+[.,]\d{2})""")
        val totalPattern = Regex("""(?i)^\s*(total|amount\s*due|balance)\s*:?\s*\$?\s*(\d+[.,]\d{2})""")
        val subtotalPattern = Regex("""(?i)^\s*(subtotal|sub\s*total|sub-total)\s*:?\s*\$?\s*(\d+[.,]\d{2})""")

        // Lines that indicate tip/gratuity - skip these (user sets tip manually)
        val tipLinePattern = Regex("""(?i)(gratuity|tip\s*(%|percent|for)|suggested\s*tip|tip\s*\$)""")

        // Lines to skip (headers, footers, metadata, payment info)
        val skipPatterns = listOf(
            Regex("""(?i)^\s*(thank\s*you|welcome|have\s*a|come\s*again)"""),
            Regex("""(?i)(visa|mastercard|amex|debit|credit|card\s*#|auth\s*#?|merchant|terminal)"""),
            Regex("""(?i)^\s*(server|table|check\s*#|order\s*#|guest|receipt|store|ordered|date|time)"""),
            Regex("""(?i)^\s*\d{1,2}[/\-]\d{1,2}[/\-]\d{2,4}"""),  // Date lines
            Regex("""(?i)^\s*\d{3}[-.]?\d{3}[-.]?\d{4}"""),  // Phone numbers
            Regex("""(?i)(http|www\.|\.com|\.net)"""),  // URLs
            Regex("""(?i)^\s*(your\s*feedback|share\s*your|thoughts)"""),
            Regex("""(?i)^\s*\d{1,2}:\d{2}\s*(am|pm)?"""),  // Time lines
            Regex("""(?i)^\s*(change|cash|paid|tendered|balance\s*due)"""),
            Regex("""(?i)(tip\s*percentages|price\s*before\s*taxes)"""),
            Regex("""(?i)^\s*\d+%\s*:?\s*\(?\s*tip"""),  // "18%: (Tip $69.82 ...)" suggested tip lines
        )

        // Track if we've passed the subtotal/total section (stop looking for items after)
        var pastSubtotal = false

        for (line in lines) {
            val trimmedLine = line.trim()

            // Skip empty or very short lines
            if (trimmedLine.length < 2) continue

            // Check for subtotal
            val subtotalMatch = subtotalPattern.find(trimmedLine)
            if (subtotalMatch != null) {
                subtotal = parsePrice(subtotalMatch.groupValues[2])
                pastSubtotal = true
                continue
            }

            // Check for tax
            val taxMatch = taxPattern.find(trimmedLine)
            if (taxMatch != null) {
                tax = parsePrice(taxMatch.groupValues[1])
                pastSubtotal = true
                continue
            }

            // Check for total
            val totalMatch = totalPattern.find(trimmedLine)
            if (totalMatch != null) {
                total = parsePrice(totalMatch.groupValues[2])
                pastSubtotal = true
                continue
            }

            // Check for tip/gratuity lines (skip - user sets tip manually)
            if (tipLinePattern.containsMatchIn(trimmedLine)) {
                pastSubtotal = true
                continue
            }

            // Skip known non-item lines
            if (skipPatterns.any { it.containsMatchIn(trimmedLine) }) {
                continue
            }

            // Don't look for items after subtotal/total section
            if (pastSubtotal) continue

            // Try to extract item with price (prefer $ prefixed prices)
            var priceMatch = pricePattern.findAll(trimmedLine).lastOrNull()
            if (priceMatch == null) {
                // Fallback: look for a number with 2 decimal places
                priceMatch = pricePatternNoDollar.findAll(trimmedLine).lastOrNull()
            }

            if (priceMatch != null) {
                val price = parsePrice(priceMatch.groupValues.getOrElse(1) { priceMatch.value })
                if (price >= 0 && price < 10000) { // Allow $0.00 items
                    // Extract item name: everything before the price
                    val nameEndIndex = priceMatch.range.first
                    var itemName = trimmedLine.substring(0, nameEndIndex)
                        .replace(Regex("""\$"""), "")
                        .trim()

                    // Try to extract quantity from the beginning (e.g., "8 Golden Soup")
                    var quantity = 1
                    val qtyMatch = Regex("""^(\d+)\s+""").find(itemName)
                    if (qtyMatch != null) {
                        val qty = qtyMatch.groupValues[1].toIntOrNull()
                        if (qty != null && qty in 1..99) {
                            quantity = qty
                            itemName = itemName.substring(qtyMatch.range.last + 1).trim()
                        }
                    }

                    // Also handle "2x Item" format
                    val qtyXMatch = Regex("""^(\d+)\s*[xX]\s*""").find(itemName)
                    if (qtyXMatch != null) {
                        val qty = qtyXMatch.groupValues[1].toIntOrNull()
                        if (qty != null && qty in 1..99) {
                            quantity = qty
                            itemName = itemName.substring(qtyXMatch.range.last + 1).trim()
                        }
                    }

                    // Clean up trailing whitespace, dashes, dots
                    itemName = itemName.replace(Regex("""[\s.\-:]+$"""), "").trim()

                    if (itemName.isNotBlank() && itemName.length > 1) {
                        items.add(
                            ReceiptItem(
                                id = itemId++,
                                name = itemName,
                                price = price,
                                quantity = quantity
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
