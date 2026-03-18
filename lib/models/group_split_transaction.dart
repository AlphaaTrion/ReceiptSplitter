import 'dart:convert';

enum TransactionSourceType { receipt, manual }

class GroupSplitTransaction {
  final int? id;
  final int groupSplitId;
  final String description;
  final double totalAmount;
  final String payerPersonName;
  final int createdAt;
  final TransactionSourceType sourceType;
  final int? sourceId;
  final List<GroupSplitTransactionShare> shares;

  GroupSplitTransaction({
    this.id,
    required this.groupSplitId,
    required this.description,
    required this.totalAmount,
    required this.payerPersonName,
    int? createdAt,
    required this.sourceType,
    this.sourceId,
    List<GroupSplitTransactionShare>? shares,
  })  : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch,
        shares = shares ?? [];

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'groupSplitId': groupSplitId,
        'description': description,
        'totalAmount': totalAmount,
        'payerPersonName': payerPersonName,
        'createdAt': createdAt,
        'sourceType': sourceType == TransactionSourceType.receipt ? 'RECEIPT' : 'MANUAL',
        'sourceId': sourceId,
      };

  factory GroupSplitTransaction.fromMap(Map<String, dynamic> map, {List<GroupSplitTransactionShare>? shares}) =>
      GroupSplitTransaction(
        id: map['id'] as int?,
        groupSplitId: map['groupSplitId'] as int,
        description: map['description'] as String,
        totalAmount: (map['totalAmount'] as num).toDouble(),
        payerPersonName: map['payerPersonName'] as String,
        createdAt: map['createdAt'] as int,
        sourceType: (map['sourceType'] as String) == 'RECEIPT'
            ? TransactionSourceType.receipt
            : TransactionSourceType.manual,
        sourceId: map['sourceId'] as int?,
        shares: shares ?? [],
      );
}

class GroupSplitTransactionShare {
  final int? id;
  final int transactionId;
  final String personName;
  final double owedAmount;
  final double paidAmount;

  GroupSplitTransactionShare({
    this.id,
    required this.transactionId,
    required this.personName,
    required this.owedAmount,
    required this.paidAmount,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'transactionId': transactionId,
        'personName': personName,
        'owedAmount': owedAmount,
        'paidAmount': paidAmount,
      };

  factory GroupSplitTransactionShare.fromMap(Map<String, dynamic> map) =>
      GroupSplitTransactionShare(
        id: map['id'] as int?,
        transactionId: map['transactionId'] as int,
        personName: map['personName'] as String,
        owedAmount: (map['owedAmount'] as num).toDouble(),
        paidAmount: (map['paidAmount'] as num).toDouble(),
      );
}
