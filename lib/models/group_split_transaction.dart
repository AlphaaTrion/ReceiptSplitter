import 'dart:convert';

enum TransactionSourceType {
  receipt,
  manual,
  settlement;

  String toDbString() {
    switch (this) {
      case TransactionSourceType.receipt:
        return 'RECEIPT';
      case TransactionSourceType.settlement:
        return 'SETTLEMENT';
      case TransactionSourceType.manual:
        return 'MANUAL';
    }
  }

  static TransactionSourceType fromDbString(String? value) {
    switch (value) {
      case 'RECEIPT':
        return TransactionSourceType.receipt;
      case 'SETTLEMENT':
        return TransactionSourceType.settlement;
      default:
        return TransactionSourceType.manual;
    }
  }
}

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

  bool get isSettlement => sourceType == TransactionSourceType.settlement;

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
        'sourceType': sourceType.toDbString(),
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
        sourceType: TransactionSourceType.fromDbString(map['sourceType'] as String?),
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
