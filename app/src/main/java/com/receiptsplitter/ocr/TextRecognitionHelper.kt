package com.receiptsplitter.ocr

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Rect
import android.net.Uri
import android.content.Context
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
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
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

class TextRecognitionHelper {

    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.Builder().build())

    suspend fun recognizeTextFromUri(context: Context, uri: Uri): ReceiptData {
        val bitmap = withContext(Dispatchers.IO) {
            val filePath = if (uri.scheme == "file") uri.path else null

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

            val options = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            BitmapFactory.decodeFile(filePath, options)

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
        val visionText = suspendCancellableCoroutine { continuation ->
            recognizer.process(image)
                .addOnSuccessListener { text ->
                    continuation.resume(text)
                }
                .addOnFailureListener { e ->
                    continuation.resumeWithException(e)
                }
        }

        // First try spatial parsing using bounding boxes (handles multi-column receipts)
        val spatialResult = parseSpatial(visionText)
        if (spatialResult.items.isNotEmpty()) {
            return spatialResult
        }

        // Fallback to line-by-line text parsing
        return parseReceiptText(visionText.text)
    }

    /**
     * Spatial parsing: uses bounding box positions from ML Kit to merge
     * text lines that are at the same vertical position. This handles
     * receipts where item names (left column) and prices (right column)
     * are returned as separate text blocks.
     */
    private fun parseSpatial(visionText: Text): ReceiptData {
        // Collect all lines with their bounding boxes
        data class PositionedLine(val text: String, val box: Rect)

        val allLines = mutableListOf<PositionedLine>()
        for (block in visionText.textBlocks) {
            for (line in block.lines) {
                val box = line.boundingBox ?: continue
                allLines.add(PositionedLine(line.text, box))
            }
        }

        if (allLines.isEmpty()) return ReceiptData()

        // Sort by vertical position (top of bounding box)
        allLines.sortBy { it.box.top }

        // Group lines that overlap vertically (same visual row on receipt)
        // Two lines are on the same row if their vertical centers are close
        val rows = mutableListOf<MutableList<PositionedLine>>()
        for (line in allLines) {
            val lineCenterY = (line.box.top + line.box.bottom) / 2
            val lineHeight = line.box.bottom - line.box.top

            // Find an existing row whose vertical center is close to this line's
            val matchingRow = rows.lastOrNull { row ->
                val rowTop = row.minOf { it.box.top }
                val rowBottom = row.maxOf { it.box.bottom }
                val rowCenterY = (rowTop + rowBottom) / 2
                val threshold = max(lineHeight, rowBottom - rowTop) * 0.6
                abs(lineCenterY - rowCenterY) < threshold
            }

            if (matchingRow != null) {
                matchingRow.add(line)
            } else {
                rows.add(mutableListOf(line))
            }
        }

        // For each row, sort elements left to right and combine text
        val mergedLines = rows.map { row ->
            row.sortBy { it.box.left }
            row.joinToString("  ") { it.text }
        }

        // Now parse the merged lines
        return parseReceiptText(mergedLines.joinToString("\n"))
    }

    fun parseReceiptText(rawText: String): ReceiptData {
        val lines = rawText.lines().filter { it.isNotBlank() }
        val items = mutableListOf<ReceiptItem>()
        var tax = 0.0
        var total = 0.0
        var subtotal = 0.0
        var itemId = 0

        // Price pattern: dollar sign followed by digits (most reliable)
        val priceWithDollar = Regex("""\$\s*(\d+[.,]\d{2})""")
        // Fallback: standalone number with exactly 2 decimal places, not followed by %
        val priceNoDollar = Regex("""(?<!\d)(\d+\.\d{2})(?![\d%])""")

        // Summary line patterns (subtotal, tax, total, gratuity)
        val subtotalPattern = Regex("""(?i)(subtotal|sub\s*total|sub-total)""")
        val taxPattern = Regex("""(?i)^[^a-z]*tax\b""")
        val totalPattern = Regex("""(?i)^[^a-z]*total\b""")
        val tipLinePattern = Regex("""(?i)(gratuity|suggested\s*tip)""")

        // Lines to skip
        val skipPatterns = listOf(
            Regex("""(?i)(thank\s*you|welcome|have\s*a|come\s*again)"""),
            Regex("""(?i)(visa|mastercard|amex|debit|credit|card\s*#|auth\s*#?|merchant|terminal)"""),
            Regex("""(?i)(server|waiter|cashier)\s*[:.]"""),
            Regex("""(?i)^\s*(table|check\s*#|order\s*#|guest\s*count|ordered|receipt\s*#)"""),
            Regex("""(?i)^\s*\d{1,2}[/\-]\d{1,2}[/\-]\d{2,4}"""),
            Regex("""(?i)\d{3}[-.]?\d{3}[-.]?\d{4}"""),
            Regex("""(?i)(http|www\.|\.com|\.net|\.org)"""),
            Regex("""(?i)(your\s*feedback|share\s*your|thoughts\s*here)"""),
            Regex("""(?i)^\s*(change|cash|paid|tendered|balance\s*due)"""),
            Regex("""(?i)(tip\s*percentages|price\s*before\s*taxes)"""),
            Regex("""(?i)^\s*\d+%\s*:?\s*\(?\s*(tip|total)"""),
        )

        // Track if we've hit the summary section
        var pastItemSection = false
        // Collect lines without prices that might be item name continuations
        var lastItemIndex = -1

        for (line in lines) {
            val trimmedLine = line.trim()
            if (trimmedLine.length < 2) continue

            // Skip known non-item lines first
            if (skipPatterns.any { it.containsMatchIn(trimmedLine) }) {
                continue
            }

            // Extract all prices from this line
            val dollarPrices = priceWithDollar.findAll(trimmedLine).toList()
            val allPrices = dollarPrices.ifEmpty {
                priceNoDollar.findAll(trimmedLine).toList()
            }
            val lastPrice = allPrices.lastOrNull()
            val priceValue = if (lastPrice != null) {
                parsePrice(lastPrice.groupValues[1])
            } else {
                null
            }

            // Check for subtotal
            if (subtotalPattern.containsMatchIn(trimmedLine)) {
                if (priceValue != null) subtotal = priceValue
                pastItemSection = true
                continue
            }

            // Check for total (but not subtotal)
            if (totalPattern.containsMatchIn(trimmedLine) &&
                !subtotalPattern.containsMatchIn(trimmedLine)) {
                if (priceValue != null) total = priceValue
                pastItemSection = true
                continue
            }

            // Check for tax
            if (taxPattern.containsMatchIn(trimmedLine)) {
                if (priceValue != null) tax = priceValue
                pastItemSection = true
                continue
            }

            // Check for tip/gratuity
            if (tipLinePattern.containsMatchIn(trimmedLine)) {
                pastItemSection = true
                continue
            }

            // Don't add items after the summary section
            if (pastItemSection) continue

            // If this line has a price, try to extract as an item
            if (lastPrice != null && priceValue != null && priceValue < 10000) {
                val nameEndIndex = lastPrice.range.first
                var itemName = trimmedLine.substring(0, nameEndIndex)
                    .replace(Regex("""\$"""), "")
                    .trim()

                // Extract quantity from beginning
                var quantity = 1
                val qtyMatch = Regex("""^(\d+)\s*[xX]?\s+""").find(itemName)
                if (qtyMatch != null) {
                    val qty = qtyMatch.groupValues[1].toIntOrNull()
                    if (qty != null && qty in 1..99) {
                        quantity = qty
                        itemName = itemName.substring(qtyMatch.range.last + 1).trim()
                    }
                }

                // Clean up trailing punctuation
                itemName = itemName.replace(Regex("""[\s.\-:]+$"""), "").trim()

                if (itemName.isNotBlank() && itemName.length > 1) {
                    items.add(
                        ReceiptItem(
                            id = itemId++,
                            name = itemName,
                            price = priceValue,
                            quantity = quantity
                        )
                    )
                    lastItemIndex = items.size - 1
                } else if (itemName.isBlank() && items.isNotEmpty()) {
                    // Price-only line - might belong to previous item (multi-line item name)
                    // Skip standalone price lines
                }
            } else if (lastPrice == null && items.isNotEmpty() && !pastItemSection) {
                // Line with no price - might be a continuation of the previous item name
                // e.g., "Sapporobglass" on a new line after "1 Glass Asahi"
                val text = trimmedLine.replace(Regex("""^[\s\-]+"""), "").trim()
                if (text.isNotBlank() && text.length > 1 && lastItemIndex >= 0 &&
                    !text.matches(Regex("""^\d+$""")) && // Not a standalone number
                    text.first().isLetter()) { // Starts with a letter
                    val prevItem = items[lastItemIndex]
                    items[lastItemIndex] = prevItem.copy(
                        name = "${prevItem.name} ${text}"
                    )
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
