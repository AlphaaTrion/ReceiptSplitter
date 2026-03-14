import 'dart:io';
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

    // Try spatial parsing first (groups text by vertical position)
    var result = _spatialParse(recognizedText);
    if (result.items.isEmpty) {
      // Fallback to line-by-line
      result = _lineParse(recognizedText);
    }
    return result;
  }

  OcrResult _spatialParse(RecognizedText recognizedText) {
    // Collect all text elements with bounding boxes
    final elements = <_TextElement>[];
    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        for (final element in line.elements) {
          final box = element.boundingBox;
          elements.add(_TextElement(
            text: element.text,
            left: box.left,
            top: box.top,
            bottom: box.bottom,
            right: box.right,
          ));
        }
      }
    }

    if (elements.isEmpty) {
      return OcrResult(items: [], subtotal: 0, tax: 0, total: 0);
    }

    // Sort by vertical position
    elements.sort((a, b) => a.top.compareTo(b.top));

    // Group into rows (elements within similar Y position)
    final rows = <List<_TextElement>>[];
    List<_TextElement> currentRow = [elements.first];
    for (int i = 1; i < elements.length; i++) {
      final midCurrent = (currentRow.first.top + currentRow.first.bottom) / 2;
      final midNext = (elements[i].top + elements[i].bottom) / 2;
      final height = currentRow.first.bottom - currentRow.first.top;
      if ((midNext - midCurrent).abs() < height * 0.5) {
        currentRow.add(elements[i]);
      } else {
        rows.add(currentRow);
        currentRow = [elements[i]];
      }
    }
    rows.add(currentRow);

    // Build row strings (left to right)
    final items = <ReceiptItem>[];
    double subtotal = 0;
    double tax = 0;
    double total = 0;
    bool pastSubtotal = false;

    for (final row in rows) {
      row.sort((a, b) => a.left.compareTo(b.left));
      final rowText = row.map((e) => e.text).join(' ');

      if (pastSubtotal) {
        // Look for tax/total after subtotal
        final taxMatch = RegExp(r'tax[:\s]*\$?([\d]+\.[\d]{2})', caseSensitive: false).firstMatch(rowText);
        final totalMatch = RegExp(r'total[:\s]*\$?([\d]+\.[\d]{2})', caseSensitive: false).firstMatch(rowText);
        if (taxMatch != null) {
          tax = double.tryParse(taxMatch.group(1)!) ?? tax;
        }
        if (totalMatch != null) {
          total = double.tryParse(totalMatch.group(1)!) ?? total;
        }
        continue;
      }

      // Check for subtotal/total markers
      final lowerRow = rowText.toLowerCase();
      if (lowerRow.contains('subtotal') || lowerRow.contains('sub total')) {
        final match = RegExp(r'\$?([\d]+\.[\d]{2})').firstMatch(rowText);
        if (match != null) subtotal = double.tryParse(match.group(1)!) ?? 0;
        pastSubtotal = true;
        continue;
      }
      if (lowerRow.contains('total') && !lowerRow.contains('subtotal')) {
        final match = RegExp(r'\$?([\d]+\.[\d]{2})').firstMatch(rowText);
        if (match != null) total = double.tryParse(match.group(1)!) ?? 0;
        pastSubtotal = true;
        continue;
      }

      // Skip gratuity/tip suggestion lines
      if (lowerRow.contains('gratuity') || lowerRow.contains('tip') ||
          lowerRow.contains('suggested') || lowerRow.contains('merchant copy')) {
        continue;
      }

      // Try to extract item: look for a price pattern
      final priceMatches = RegExp(r'\$?([\d]+\.[\d]{2})(?!%)').allMatches(rowText).toList();
      if (priceMatches.isEmpty) continue;

      // Last price match is typically the item price
      final priceMatch = priceMatches.last;
      final price = double.tryParse(priceMatch.group(1)!) ?? 0;

      // Extract name (everything before the price)
      String itemName = rowText.substring(0, priceMatch.start).trim();

      // Remove leading quantity (e.g., "8 Golden Soup")
      int qty = 1;
      final qtyMatch = RegExp(r'^(\d+)\s+').firstMatch(itemName);
      if (qtyMatch != null) {
        qty = int.tryParse(qtyMatch.group(1)!) ?? 1;
        itemName = itemName.substring(qtyMatch.end).trim();
      }

      // Clean up name
      itemName = itemName.replaceAll(RegExp(r'[\$\#\*]+'), '').trim();
      if (itemName.isEmpty) continue;
      // Skip if price has % (it's a percentage, not an item)
      if (rowText.contains('${priceMatch.group(1)}%')) continue;

      items.add(ReceiptItem(name: itemName, price: price, quantity: qty));
    }

    // Recompute subtotal from items
    final computedSubtotal = items.fold(0.0, (sum, item) => sum + item.totalPrice);
    if (subtotal == 0) subtotal = computedSubtotal;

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
        final lower = text.toLowerCase();

        if (pastSubtotal) {
          final taxMatch = RegExp(r'tax[:\s]*\$?([\d]+\.[\d]{2})', caseSensitive: false).firstMatch(text);
          if (taxMatch != null) tax = double.tryParse(taxMatch.group(1)!) ?? tax;
          continue;
        }

        if (lower.contains('subtotal') || lower.contains('sub total')) {
          final match = RegExp(r'\$?([\d]+\.[\d]{2})').firstMatch(text);
          if (match != null) subtotal = double.tryParse(match.group(1)!) ?? 0;
          pastSubtotal = true;
          continue;
        }

        if (lower.contains('total') && !lower.contains('subtotal')) {
          final match = RegExp(r'\$?([\d]+\.[\d]{2})').firstMatch(text);
          if (match != null) total = double.tryParse(match.group(1)!) ?? 0;
          pastSubtotal = true;
          continue;
        }

        if (lower.contains('gratuity') || lower.contains('tip') ||
            lower.contains('suggested')) continue;

        final priceMatches = RegExp(r'\$?([\d]+\.[\d]{2})(?!%)').allMatches(text).toList();
        if (priceMatches.isEmpty) continue;

        final priceMatch = priceMatches.last;
        final price = double.tryParse(priceMatch.group(1)!) ?? 0;
        String itemName = text.substring(0, priceMatch.start).trim();

        int qty = 1;
        final qtyMatch = RegExp(r'^(\d+)\s+').firstMatch(itemName);
        if (qtyMatch != null) {
          qty = int.tryParse(qtyMatch.group(1)!) ?? 1;
          itemName = itemName.substring(qtyMatch.end).trim();
        }

        itemName = itemName.replaceAll(RegExp(r'[\$\#\*]+'), '').trim();
        if (itemName.isEmpty) continue;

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

class _TextElement {
  final String text;
  final double left;
  final double top;
  final double bottom;
  final double right;

  _TextElement({
    required this.text,
    required this.left,
    required this.top,
    required this.bottom,
    required this.right,
  });
}
