import 'dart:convert';

class ReceiptItem {
  String name;
  double price;
  int quantity;
  List<String> assignedPersons;

  ReceiptItem({
    required this.name,
    required this.price,
    this.quantity = 1,
    List<String>? assignedPersons,
  }) : assignedPersons = assignedPersons ?? [];

  double get totalPrice => price * quantity;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'quantity': quantity,
        'assignedPersons': assignedPersons,
      };

  factory ReceiptItem.fromJson(Map<String, dynamic> json) => ReceiptItem(
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        quantity: json['quantity'] as int? ?? 1,
        assignedPersons: (json['assignedPersons'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
      );

  static String encodeList(List<ReceiptItem> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ReceiptItem> decodeList(String jsonStr) =>
      (jsonDecode(jsonStr) as List<dynamic>)
          .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
          .toList();

  ReceiptItem copyWith({
    String? name,
    double? price,
    int? quantity,
    List<String>? assignedPersons,
  }) =>
      ReceiptItem(
        name: name ?? this.name,
        price: price ?? this.price,
        quantity: quantity ?? this.quantity,
        assignedPersons: assignedPersons ?? List.from(this.assignedPersons),
      );
}
