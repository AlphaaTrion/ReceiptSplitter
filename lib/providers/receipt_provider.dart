import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/receipt_item.dart';
import '../services/ocr_service.dart';

class ReceiptProvider extends ChangeNotifier {
  final OcrService _ocrService = OcrService();
  List<ReceiptItem> _items = [];
  double _tax = 0;
  double _tipPercentage = 18.0;
  double _customTipAmount = 0;
  bool _useCustomTip = false;
  bool _tipOnTotal = false;
  List<String> _people = [];
  String _groupName = '';
  String? _payer;
  bool _isProcessing = false;
  String? _errorMessage;
  String? _receiptImagePath;

  List<ReceiptItem> get items => _items;
  double get tax => _tax;
  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.totalPrice);
  double get total => subtotal + _tax;
  double get tipPercentage => _tipPercentage;
  double get customTipAmount => _customTipAmount;
  bool get useCustomTip => _useCustomTip;
  bool get tipOnTotal => _tipOnTotal;
  double get tipAmount {
    if (_useCustomTip) return _customTipAmount;
    final base = _tipOnTotal ? total : subtotal;
    return base * _tipPercentage / 100;
  }
  double get grandTotal => total + tipAmount;
  List<String> get people => _people;
  String get groupName => _groupName;
  String? get payer => _payer;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  String? get receiptImagePath => _receiptImagePath;

  Future<void> processImage(ImageSource source) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (picked == null) {
        _isProcessing = false;
        notifyListeners();
        return;
      }

      // Copy image to app directory for persistence
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await File(picked.path).copy(p.join(appDir.path, fileName));
      _receiptImagePath = savedFile.path;

      final result = await _ocrService.processImage(picked.path);
      _items = result.items;
      _tax = result.tax;
      _isProcessing = false;
      notifyListeners();
    } catch (e) {
      _isProcessing = false;
      _errorMessage = 'Failed to process receipt: $e';
      notifyListeners();
    }
  }

  void setItems(List<ReceiptItem> items) {
    _items = items;
    notifyListeners();
  }

  void addItem(ReceiptItem item) {
    _items.add(item);
    notifyListeners();
  }

  void updateItem(int index, ReceiptItem item) {
    if (index >= 0 && index < _items.length) {
      _items[index] = item;
      notifyListeners();
    }
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void setTax(double tax) {
    _tax = tax;
    notifyListeners();
  }

  void setTipPercentage(double percentage) {
    _tipPercentage = percentage;
    _useCustomTip = false;
    notifyListeners();
  }

  void setCustomTipAmount(double amount) {
    _customTipAmount = amount;
    _useCustomTip = true;
    notifyListeners();
  }

  void setTipOnTotal(bool value) {
    _tipOnTotal = value;
    notifyListeners();
  }

  void setPeople(List<String> people) {
    _people = people;
    notifyListeners();
  }

  void setGroupName(String name) {
    _groupName = name;
    notifyListeners();
  }

  void setPayer(String? payer) {
    _payer = payer;
    notifyListeners();
  }

  void togglePersonForItem(int itemIndex, String person) {
    if (itemIndex < 0 || itemIndex >= _items.length) return;
    final item = _items[itemIndex];
    final newAssigned = List<String>.from(item.assignedPersons);
    if (newAssigned.contains(person)) {
      newAssigned.remove(person);
    } else {
      newAssigned.add(person);
    }
    _items[itemIndex] = item.copyWith(assignedPersons: newAssigned);
    notifyListeners();
  }

  Map<String, SplitResult> calculateSplit() {
    final results = <String, SplitResult>{};
    for (final person in _people) {
      results[person] = SplitResult(personName: person);
    }

    for (final item in _items) {
      if (item.assignedPersons.isEmpty) continue;
      final share = item.totalPrice / item.assignedPersons.length;
      for (final person in item.assignedPersons) {
        if (results.containsKey(person)) {
          results[person]!.itemsTotal += share;
        }
      }
    }

    // Proportional tax and tip
    final itemsGrandTotal = results.values.fold(0.0, (sum, r) => sum + r.itemsTotal);
    if (itemsGrandTotal > 0) {
      for (final result in results.values) {
        final proportion = result.itemsTotal / itemsGrandTotal;
        result.taxShare = _tax * proportion;
        result.tipShare = tipAmount * proportion;
        result.total = result.itemsTotal + result.taxShare + result.tipShare;
      }
    }

    return results;
  }

  void reset() {
    _items = [];
    _tax = 0;
    _tipPercentage = 18.0;
    _customTipAmount = 0;
    _useCustomTip = false;
    _tipOnTotal = false;
    _people = [];
    _groupName = '';
    _payer = null;
    _isProcessing = false;
    _errorMessage = null;
    _receiptImagePath = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }
}

class SplitResult {
  final String personName;
  double itemsTotal;
  double taxShare;
  double tipShare;
  double total;

  SplitResult({
    required this.personName,
    this.itemsTotal = 0,
    this.taxShare = 0,
    this.tipShare = 0,
    this.total = 0,
  });
}
