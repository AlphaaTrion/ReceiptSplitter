import 'dart:convert';

class SplitHistory {
  final int? id;
  final String groupName;
  final List<String> members;
  final double subtotal;
  final double tax;
  final double tipAmount;
  final double tipPercentage;
  final double total;
  final Map<String, double> personTotals;
  final int timestamp;
  final String? receiptImagePath;
  final String? itemsJson;

  SplitHistory({
    this.id,
    required this.groupName,
    required this.members,
    required this.subtotal,
    required this.tax,
    required this.tipAmount,
    required this.tipPercentage,
    required this.total,
    required this.personTotals,
    int? timestamp,
    this.receiptImagePath,
    this.itemsJson,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'groupName': groupName,
        'members': jsonEncode(members),
        'subtotal': subtotal,
        'tax': tax,
        'tipAmount': tipAmount,
        'tipPercentage': tipPercentage,
        'total': total,
        'personTotals': jsonEncode(personTotals),
        'timestamp': timestamp,
        'receiptImagePath': receiptImagePath,
        'itemsJson': itemsJson,
      };

  factory SplitHistory.fromMap(Map<String, dynamic> map) => SplitHistory(
        id: map['id'] as int?,
        groupName: map['groupName'] as String,
        members: (jsonDecode(map['members'] as String) as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        subtotal: (map['subtotal'] as num).toDouble(),
        tax: (map['tax'] as num).toDouble(),
        tipAmount: (map['tipAmount'] as num).toDouble(),
        tipPercentage: (map['tipPercentage'] as num).toDouble(),
        total: (map['total'] as num).toDouble(),
        personTotals:
            (jsonDecode(map['personTotals'] as String) as Map<String, dynamic>)
                .map((k, v) => MapEntry(k, (v as num).toDouble())),
        timestamp: map['timestamp'] as int,
        receiptImagePath: map['receiptImagePath'] as String?,
        itemsJson: map['itemsJson'] as String?,
      );
}
