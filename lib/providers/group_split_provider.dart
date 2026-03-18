import 'package:flutter/material.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../services/database_service.dart';
import '../services/group_split_service.dart';

class GroupSplitProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  List<GroupSplit> _groupSplits = [];
  List<GroupSplitTransaction> _currentTransactions = [];
  GroupSplit? _currentGroupSplit;

  List<GroupSplit> get groupSplits => _groupSplits;
  List<GroupSplitTransaction> get currentTransactions => _currentTransactions;
  GroupSplit? get currentGroupSplit => _currentGroupSplit;

  Future<void> loadGroupSplits() async {
    _groupSplits = await _db.getGroupSplits();
    notifyListeners();
  }

  Future<int> addGroupSplit(GroupSplit groupSplit) async {
    final id = await _db.insertGroupSplit(groupSplit);
    await loadGroupSplits();
    return id;
  }

  Future<void> updateGroupSplit(GroupSplit groupSplit) async {
    await _db.updateGroupSplit(groupSplit);
    await loadGroupSplits();
    if (_currentGroupSplit?.id == groupSplit.id) {
      _currentGroupSplit = groupSplit;
    }
  }

  Future<void> deleteGroupSplit(int id) async {
    await _db.deleteGroupSplit(id);
    _groupSplits.removeWhere((gs) => gs.id == id);
    if (_currentGroupSplit?.id == id) {
      _currentGroupSplit = null;
      _currentTransactions = [];
    }
    notifyListeners();
  }

  Future<void> loadTransactions(int groupSplitId) async {
    _currentGroupSplit = await _db.getGroupSplit(groupSplitId);
    _currentTransactions = await _db.getGroupSplitTransactions(groupSplitId);
    notifyListeners();
  }

  Future<int> addTransaction(GroupSplitTransaction transaction) async {
    final id = await _db.insertGroupSplitTransaction(transaction);
    await loadTransactions(transaction.groupSplitId);
    await loadGroupSplits();
    return id;
  }

  Future<void> deleteTransaction(int transactionId, int groupSplitId) async {
    await _db.deleteGroupSplitTransaction(transactionId, groupSplitId);
    await loadTransactions(groupSplitId);
    await loadGroupSplits();
  }

  Map<String, PersonBalance> getBalances() {
    return GroupSplitService.getBalances(_currentTransactions);
  }

  List<SettlementPayment> getSettlementPlan() {
    return GroupSplitService.getSettlementPlan(_currentTransactions);
  }

  /// Get list of group splits for a dropdown/picker
  Future<List<GroupSplit>> getGroupSplitsForProfile(int profileId) async {
    final allSplits = await _db.getGroupSplits();
    return allSplits.where((gs) => gs.profileId == profileId).toList();
  }
}
