import 'package:flutter/material.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../services/database_service.dart';
import '../services/group_split_service.dart';

class DeletedGroupSplitSnapshot {
  final GroupSplit groupSplit;
  final List<GroupSplitTransaction> transactions;

  DeletedGroupSplitSnapshot({
    required this.groupSplit,
    required this.transactions,
  });
}

class GroupSplitSummary {
  final double totalSpend;
  final int expenseCount;
  final bool isAllSettled;
  final List<GroupSplitTransaction> transactions;

  const GroupSplitSummary({
    required this.totalSpend,
    required this.expenseCount,
    required this.isAllSettled,
    required this.transactions,
  });

  bool isSettledWithMerges(
    List<String> members,
    Map<String, List<String>> mergedGroups,
  ) {
    if (transactions.isEmpty) return false;
    final activeMerges = <String, List<String>>{};
    for (final entry in mergedGroups.entries) {
      final valid = entry.value.where((m) => members.contains(m)).toList();
      if (valid.length >= 2) {
        activeMerges[entry.key] = valid;
      }
    }
    if (activeMerges.isEmpty) return isAllSettled;
    final raw = GroupSplitService.getBalances(transactions);
    final merged = GroupSplitService.applyMerges(raw, members, activeMerges);
    return GroupSplitService.isAllSettledFromBalances(merged);
  }
}

class GroupSplitProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  List<GroupSplit> _groupSplits = [];
  List<GroupSplitTransaction> _currentTransactions = [];
  GroupSplit? _currentGroupSplit;
  final Map<int, GroupSplitSummary> _summaries = {};

  List<GroupSplit> get groupSplits => _groupSplits;
  List<GroupSplitTransaction> get currentTransactions => _currentTransactions;
  GroupSplit? get currentGroupSplit => _currentGroupSplit;
  GroupSplitSummary? getSummary(int? groupSplitId) =>
      groupSplitId != null ? _summaries[groupSplitId] : null;

  GroupSplitSummary _buildSummary(List<GroupSplitTransaction> txns) {
    final expenses = txns.where((t) => !t.isSettlement).toList();
    final total = expenses.fold<double>(0.0, (sum, t) => sum + t.totalAmount);
    return GroupSplitSummary(
      totalSpend: total,
      expenseCount: expenses.length,
      isAllSettled: GroupSplitService.isAllSettled(txns),
      transactions: txns,
    );
  }

  Future<void> loadGroupSplits() async {
    _groupSplits = await _db.getGroupSplits();
    _summaries.clear();
    for (final gs in _groupSplits) {
      if (gs.id != null) {
        final txns = await _db.getGroupSplitTransactions(gs.id!);
        _summaries[gs.id!] = _buildSummary(txns);
      }
    }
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

  Future<DeletedGroupSplitSnapshot?> deleteGroupSplit(int id) async {
    final existing = await _db.getGroupSplit(id);
    final transactions = existing != null
        ? await _db.getGroupSplitTransactions(id)
        : <GroupSplitTransaction>[];

    _groupSplits.removeWhere((gs) => gs.id == id);
    if (_currentGroupSplit?.id == id) {
      _currentGroupSplit = null;
      _currentTransactions = [];
    }
    notifyListeners();

    await _db.deleteGroupSplit(id);

    if (existing == null) return null;
    return DeletedGroupSplitSnapshot(
      groupSplit: existing,
      transactions: transactions,
    );
  }

  Future<int> restoreGroupSplit(DeletedGroupSplitSnapshot snapshot) async {
    final restoredGs = GroupSplit(
      name: snapshot.groupSplit.name,
      profileId: snapshot.groupSplit.profileId,
      createdAt: snapshot.groupSplit.createdAt,
      updatedAt: snapshot.groupSplit.updatedAt,
    );
    final newId = await _db.insertGroupSplit(restoredGs);

    for (final txn in snapshot.transactions) {
      final restoredShares = txn.shares
          .map((s) => GroupSplitTransactionShare(
                transactionId: 0,
                personName: s.personName,
                owedAmount: s.owedAmount,
                paidAmount: s.paidAmount,
              ))
          .toList();
      final restoredTxn = GroupSplitTransaction(
        groupSplitId: newId,
        description: txn.description,
        totalAmount: txn.totalAmount,
        payerPersonName: txn.payerPersonName,
        createdAt: txn.createdAt,
        sourceType: txn.sourceType,
        sourceId: txn.sourceId,
        shares: restoredShares,
      );
      await _db.insertGroupSplitTransaction(restoredTxn);
    }

    await loadGroupSplits();
    return newId;
  }

  Future<void> loadTransactions(int groupSplitId) async {
    _currentGroupSplit = await _db.getGroupSplit(groupSplitId);
    _currentTransactions = await _db.getGroupSplitTransactions(groupSplitId);
    _summaries[groupSplitId] = _buildSummary(_currentTransactions);
    notifyListeners();
  }

  Future<int> addTransaction(GroupSplitTransaction transaction) async {
    final id = await _db.insertGroupSplitTransaction(transaction);
    await loadTransactions(transaction.groupSplitId);
    await loadGroupSplits();
    return id;
  }

  Future<int> recordSettlement({
    required int groupSplitId,
    required String fromPerson,
    required String toPerson,
    required double amount,
  }) async {
    final settlementTxn = GroupSplitTransaction(
      groupSplitId: groupSplitId,
      description: 'Settled: $fromPerson → $toPerson',
      totalAmount: amount,
      payerPersonName: fromPerson,
      sourceType: TransactionSourceType.settlement,
      shares: [
        GroupSplitTransactionShare(
          transactionId: 0,
          personName: toPerson,
          owedAmount: amount,
          paidAmount: 0,
        ),
      ],
    );
    return addTransaction(settlementTxn);
  }

  Future<void> deleteTransaction(int transactionId, int groupSplitId) async {
    _currentTransactions.removeWhere((t) => t.id == transactionId);
    notifyListeners();
    await _db.deleteGroupSplitTransaction(transactionId, groupSplitId);
    await loadTransactions(groupSplitId);
    await loadGroupSplits();
  }

  Future<int> restoreTransaction(GroupSplitTransaction transaction) async {
    final restoredShares = transaction.shares
        .map((s) => GroupSplitTransactionShare(
              transactionId: 0,
              personName: s.personName,
              owedAmount: s.owedAmount,
              paidAmount: s.paidAmount,
            ))
        .toList();
    final restored = GroupSplitTransaction(
      groupSplitId: transaction.groupSplitId,
      description: transaction.description,
      totalAmount: transaction.totalAmount,
      payerPersonName: transaction.payerPersonName,
      createdAt: transaction.createdAt,
      sourceType: transaction.sourceType,
      sourceId: transaction.sourceId,
      shares: restoredShares,
    );
    return addTransaction(restored);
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
