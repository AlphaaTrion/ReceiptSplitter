import 'dart:convert';

class Profile {
  final int? id;
  final String name;
  final List<String> members;
  final bool isFavorite;
  final int createdAt;

  Profile({
    this.id,
    required this.name,
    required this.members,
    this.isFavorite = false,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'members': jsonEncode(members),
        'isFavorite': isFavorite ? 1 : 0,
        'createdAt': createdAt,
      };

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        id: map['id'] as int?,
        name: map['name'] as String,
        members: (jsonDecode(map['members'] as String) as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        isFavorite: (map['isFavorite'] as int?) == 1,
        createdAt: map['createdAt'] as int? ?? 0,
      );

  Profile copyWith({
    int? id,
    String? name,
    List<String>? members,
    bool? isFavorite,
  }) =>
      Profile(
        id: id ?? this.id,
        name: name ?? this.name,
        members: members ?? List.from(this.members),
        isFavorite: isFavorite ?? this.isFavorite,
        createdAt: createdAt,
      );
}
