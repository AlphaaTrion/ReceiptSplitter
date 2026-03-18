import 'package:flutter/material.dart';
import '../models/split_history.dart';
import '../models/receipt_item.dart';
import '../services/database_service.dart';

class HistoryProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  List<SplitHistory> _history = [];

  List<SplitHistory> get history => _history;

  Future<void> loadHistory() async {
    _history = await _db.getHistory();
    notifyListeners();
  }

  Future<int> addHistory(SplitHistory entry) async {
    final id = await _db.insertHistory(entry);
    _history.insert(0, SplitHistory(
      id: id,
      groupName: entry.groupName,
      members: entry.members,
      subtotal: entry.subtotal,
      tax: entry.tax,
      tipAmount: entry.tipAmount,
      tipPercentage: entry.tipPercentage,
      total: entry.total,
      personTotals: entry.personTotals,
      timestamp: entry.timestamp,
      receiptImagePath: entry.receiptImagePath,
      itemsJson: entry.itemsJson,
    ));
    notifyListeners();
    return id;
  }

  Future<void> updateHistory(SplitHistory entry) async {
    await _db.updateHistory(entry);
    final index = _history.indexWhere((h) => h.id == entry.id);
    if (index >= 0) {
      _history[index] = entry;
      notifyListeners();
    }
  }

  Future<void> deleteHistory(int id) async {
    await _db.deleteHistory(id);
    _history.removeWhere((h) => h.id == id);
    notifyListeners();
  }

  List<SplitHistory> getFiltered({
    Duration? timePeriod,
    String? groupName,
  }) {
    var filtered = List<SplitHistory>.from(_history);

    if (timePeriod != null) {
      final cutoff = DateTime.now().subtract(timePeriod).millisecondsSinceEpoch;
      filtered = filtered.where((h) => h.timestamp >= cutoff).toList();
    }

    if (groupName != null && groupName.isNotEmpty) {
      filtered = filtered.where((h) => h.groupName == groupName).toList();
    }

    return filtered;
  }

  Map<String, double> getPersonTotals({
    Duration? timePeriod,
    String? groupName,
  }) {
    final filtered = getFiltered(timePeriod: timePeriod, groupName: groupName);
    final totals = <String, double>{};
    for (final entry in filtered) {
      for (final e in entry.personTotals.entries) {
        totals[e.key] = (totals[e.key] ?? 0) + e.value;
      }
    }
    return totals;
  }

  List<String> get allGroupNames {
    return _history.map((h) => h.groupName).toSet().toList()..sort();
  }
}
