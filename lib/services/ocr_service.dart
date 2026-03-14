import 'dart:math';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/receipt_item.dart';

class OcrResult {
  final List<ReceiptItem> items;
  final double subtotal;
  final double tax;
  final double total;

  OcrResult({
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.total,
  });
}

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  Future<OcrResult> processImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _textRecognizer.processImage(inputImage);

    // Try spatial parsing first (groups text lines by vertical position)
    var result = _spatialParse(recognizedText);
    if (result.items.isEmpty) {
      // Fallback to line-by-line
      result = _lineParse(recognizedText);
    }
    return result;
  }

  /// Check if text is a skip keyword (headers, footers, non-item text)
  bool _isSkipLine(String lower) {
    const skipWords = [
      'gratuity', 'suggested', 'merchant copy', 'customer copy',
      'thank you', 'welcome', 'server:', 'cashier', 'table',
      'guest', 'check #', 'check:', 'order #',
      'date:', 'time:',
      'visa', 'mastercard', 'amex', 'discover', 'card #',
      'auth:', 'approval', 'change due', 'cash tendered',
      'balance', 'rewards', 'savings', 'you saved',
      'dine in', 'take out', 'delivery', 'phone:',
      'address', 'www.', 'http', '.com',
      'receipt', 'invoice',
    ];
    for (final word in skipWords) {
      if (lower.contains(word)) return true;
    }
    return false;
  }

  /// Check if a line is a tip suggestion line (e.g., "18% = $12.34")
  bool _isTipSuggestion(String lower) {
    if (lower.contains('tip') && (lower.contains('%') || lower.contains('guide'))) return true;
    // Pattern like "18% = $12.34" or "20% 15.00"
    if (RegExp(r'^\s*\d+\.?\d*\s*%').hasMatch(lower)) return true;
    return false;
  }

  OcrResult _spatialParse(RecognizedText recognizedText) {
    // Use ML Kit's line-level data for better grouping
    final lines = <_OcrLine>[];
    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final box = line.boundingBox;
        lines.add(_OcrLine(
          text: line.text,
          top: box.top,
          bottom: box.bottom,
          left: box.left,
          right: box.right,
        ));
      }
    }

    if (lines.isEmpty) {
      return OcrResult(items: [], subtotal: 0, tax: 0, total: 0);
    }

    // Sort lines by vertical position
    lines.sort((a, b) => a.top.compareTo(b.top));

    // Group lines that are at similar Y positions into rows
    // This handles cases where item name and price are in different blocks
    final rows = <List<_OcrLine>>[];
    List<_OcrLine> currentRow = [lines.first];
    for (int i = 1; i < lines.length; i++) {
      final midCurrent = (currentRow.first.top + currentRow.first.bottom) / 2;
      final midNext = (lines[i].top + lines[i].bottom) / 2;
      final height = currentRow.first.bottom - currentRow.first.top;
      final threshold = max(height * 0.6, 10.0);
      if ((midNext - midCurrent).abs() < threshold) {
        currentRow.add(lines[i]);
      } else {
        rows.add(currentRow);
        currentRow = [lines[i]];
      }
    }
    rows.add(currentRow);

    // Build merged row text strings, handling multi-line items
    // (e.g., item name on one line, subitem/modifier + price on next line)
    final mergedRows = <_MergedRow>[];
    for (final row in rows) {
      row.sort((a, b) => a.left.compareTo(b.left));
      final rowText = row.map((e) => e.text).join(' ');
      final leftEdge = row.first.left;
      mergedRows.add(_MergedRow(text: rowText, left: leftEdge));
    }

    // Detect the typical left margin for main items (most common left position)
    final leftPositions = mergedRows.map((r) => r.left).toList()..sort();
    final baseLeft = leftPositions.isNotEmpty ? leftPositions[leftPositions.length ~/ 4] : 0.0;

    // Merge subitem lines into the previous main item line.
    // A subitem line is one that is indented further right AND has no price,
    // OR is indented AND the previous line had no price (item name only).
    final finalRows = <String>[];
    for (int i = 0; i < mergedRows.length; i++) {
      final row = mergedRows[i];
      final rowText = row.text;
      final hasPrice = RegExp(r'[\$]?[\d]+[.,][\d]{2}').hasMatch(rowText);
      final isIndented = row.left > baseLeft + 20;

      if (finalRows.isNotEmpty && isIndented && !hasPrice) {
        // Subitem without price — append to previous row as modifier
        finalRows[finalRows.length - 1] = '${finalRows.last} $rowText';
      } else if (finalRows.isNotEmpty && hasPrice) {
        // Check if the previous row had no price — merge this price line into it
        final prevHasPrice = RegExp(r'[\$]?[\d]+[.,][\d]{2}').hasMatch(finalRows.last);
        if (!prevHasPrice) {
          finalRows[finalRows.length - 1] = '${finalRows.last} $rowText';
        } else {
          finalRows.add(rowText);
        }
      } else {
        finalRows.add(rowText);
      }
    }

    final items = <ReceiptItem>[];
    double subtotal = 0;
    double tax = 0;
    double total = 0;
    bool pastSubtotal = false;

    for (final rowText in finalRows) {
      final lowerRow = rowText.toLowerCase().trim();

      // Skip empty or very short lines
      if (lowerRow.length < 2) continue;

      // Skip header/footer/non-item lines
      if (_isSkipLine(lowerRow)) continue;
      if (_isTipSuggestion(lowerRow)) continue;

      if (pastSubtotal) {
        // After subtotal, look for tax and total
        final taxMatch = RegExp(r'tax[:\s]*[\$]?([\d]+[.,][\d]{2})', caseSensitive: false).firstMatch(rowText);
        final totalMatch = RegExp(r'(?:grand\s*)?total[:\s]*[\$]?([\d]+[.,][\d]{2})', caseSensitive: false).firstMatch(rowText);
        if (taxMatch != null) {
          tax = double.tryParse(taxMatch.group(1)!.replaceAll(',', '.')) ?? tax;
        }
        if (totalMatch != null && !lowerRow.contains('subtotal')) {
          total = double.tryParse(totalMatch.group(1)!.replaceAll(',', '.')) ?? total;
        }
        continue;
      }

      // Check for subtotal marker
      if (lowerRow.contains('subtotal') || lowerRow.contains('sub total') || lowerRow.contains('sub-total')) {
        final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(rowText);
        if (match != null) subtotal = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0;
        pastSubtotal = true;
        continue;
      }

      // Check for tax line (can appear before subtotal on some receipts)
      if (RegExp(r'^\s*(?:sales\s+)?tax', caseSensitive: false).hasMatch(lowerRow)) {
        final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(rowText);
        if (match != null) tax = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? tax;
        continue;
      }

      // Check for total marker (without subtotal)
      if (RegExp(r'^\s*(?:grand\s*)?total\b', caseSensitive: false).hasMatch(lowerRow) &&
          !lowerRow.contains('subtotal')) {
        final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(rowText);
        if (match != null) total = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0;
        pastSubtotal = true;
        continue;
      }

      // Try to extract item: look for price patterns
      // Match prices like $12.34, 12.34, but not percentages like 18%
      final priceMatches = RegExp(r'[\$]?([\d]+[.,][\d]{2})(?!\s*%)').allMatches(rowText).toList();
      if (priceMatches.isEmpty) continue;

      // The rightmost price is typically the item total
      final priceMatch = priceMatches.last;
      final priceStr = priceMatch.group(1)!.replaceAll(',', '.');
      final price = double.tryParse(priceStr) ?? 0;

      // Extract name: everything before the last price, excluding other prices
      String itemName = rowText.substring(0, priceMatch.start).trim();

      // Remove any intermediate prices from the name (e.g., unit price before total)
      itemName = itemName.replaceAll(RegExp(r'[\$]?\d+[.,]\d{2}'), '').trim();

      // Remove leading quantity (e.g., "2 Golden Soup" or "2x Golden Soup")
      int qty = 1;
      final qtyMatch = RegExp(r'^(\d+)\s*[xX]?\s+').firstMatch(itemName);
      if (qtyMatch != null) {
        final parsedQty = int.tryParse(qtyMatch.group(1)!) ?? 1;
        if (parsedQty > 0 && parsedQty < 100) {
          qty = parsedQty;
          itemName = itemName.substring(qtyMatch.end).trim();
        }
      }

      // Clean up name: remove special chars, extra whitespace
      itemName = itemName.replaceAll(RegExp(r'[\$\#\*\@]+'), '').trim();
      itemName = itemName.replaceAll(RegExp(r'\s+'), ' ').trim();
      // Remove trailing dashes, dots, or colons
      itemName = itemName.replaceAll(RegExp(r'[\-\.:\s]+$'), '').trim();

      if (itemName.isEmpty || itemName.length < 2) continue;

      // Skip lines that are just numbers or single characters
      if (RegExp(r'^[\d\s\.\,\-]+$').hasMatch(itemName)) continue;

      // Skip percentage lines (tip suggestions that slipped through)
      if (rowText.contains(RegExp(r'\d+\.?\d*\s*%'))) continue;

      items.add(ReceiptItem(name: itemName, price: price, quantity: qty));
    }

    // Recompute subtotal from items (trust our parsing over OCR total)
    final computedSubtotal = items.fold(0.0, (sum, item) => sum + item.totalPrice);

    return OcrResult(
      items: items,
      subtotal: computedSubtotal,
      tax: tax,
      total: computedSubtotal + tax,
    );
  }

  OcrResult _lineParse(RecognizedText recognizedText) {
    final items = <ReceiptItem>[];
    double subtotal = 0;
    double tax = 0;
    double total = 0;
    bool pastSubtotal = false;

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final text = line.text;
        final lower = text.toLowerCase().trim();

        if (lower.length < 2) continue;
        if (_isSkipLine(lower)) continue;
        if (_isTipSuggestion(lower)) continue;

        if (pastSubtotal) {
          final taxMatch = RegExp(r'tax[:\s]*[\$]?([\d]+[.,][\d]{2})', caseSensitive: false).firstMatch(text);
          if (taxMatch != null) tax = double.tryParse(taxMatch.group(1)!.replaceAll(',', '.')) ?? tax;
          continue;
        }

        if (lower.contains('subtotal') || lower.contains('sub total') || lower.contains('sub-total')) {
          final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(text);
          if (match != null) subtotal = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0;
          pastSubtotal = true;
          continue;
        }

        if (RegExp(r'^\s*(?:sales\s+)?tax', caseSensitive: false).hasMatch(lower)) {
          final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(text);
          if (match != null) tax = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? tax;
          continue;
        }

        if (RegExp(r'^\s*(?:grand\s*)?total\b', caseSensitive: false).hasMatch(lower) &&
            !lower.contains('subtotal')) {
          final match = RegExp(r'[\$]?([\d]+[.,][\d]{2})').firstMatch(text);
          if (match != null) total = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0;
          pastSubtotal = true;
          continue;
        }

        final priceMatches = RegExp(r'[\$]?([\d]+[.,][\d]{2})(?!\s*%)').allMatches(text).toList();
        if (priceMatches.isEmpty) continue;

        final priceMatch = priceMatches.last;
        final price = double.tryParse(priceMatch.group(1)!.replaceAll(',', '.')) ?? 0;
        String itemName = text.substring(0, priceMatch.start).trim();

        itemName = itemName.replaceAll(RegExp(r'[\$]?\d+[.,]\d{2}'), '').trim();

        int qty = 1;
        final qtyMatch = RegExp(r'^(\d+)\s*[xX]?\s+').firstMatch(itemName);
        if (qtyMatch != null) {
          final parsedQty = int.tryParse(qtyMatch.group(1)!) ?? 1;
          if (parsedQty > 0 && parsedQty < 100) {
            qty = parsedQty;
            itemName = itemName.substring(qtyMatch.end).trim();
          }
        }

        itemName = itemName.replaceAll(RegExp(r'[\$\#\*\@]+'), '').trim();
        itemName = itemName.replaceAll(RegExp(r'\s+'), ' ').trim();
        itemName = itemName.replaceAll(RegExp(r'[\-\.:\s]+$'), '').trim();

        if (itemName.isEmpty || itemName.length < 2) continue;
        if (RegExp(r'^[\d\s\.\,\-]+$').hasMatch(itemName)) continue;
        if (text.contains(RegExp(r'\d+\.?\d*\s*%'))) continue;

        items.add(ReceiptItem(name: itemName, price: price, quantity: qty));
      }
    }

    final computedSubtotal = items.fold(0.0, (sum, item) => sum + item.totalPrice);
    return OcrResult(
      items: items,
      subtotal: computedSubtotal,
      tax: tax,
      total: computedSubtotal + tax,
    );
  }

  void dispose() {
    _textRecognizer.close();
  }
}

class _OcrLine {
  final String text;
  final double top;
  final double bottom;
  final double left;
  final double right;

  _OcrLine({
    required this.text,
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
  });
}

class _MergedRow {
  final String text;
  final double left;

  _MergedRow({required this.text, required this.left});
}
