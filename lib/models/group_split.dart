class GroupSplit {
  final int? id;
  final String name;
  final int profileId;
  final int createdAt;
  final int updatedAt;

  GroupSplit({
    this.id,
    required this.name,
    required this.profileId,
    int? createdAt,
    int? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch,
        updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'profileId': profileId,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory GroupSplit.fromMap(Map<String, dynamic> map) => GroupSplit(
        id: map['id'] as int?,
        name: map['name'] as String,
        profileId: map['profileId'] as int,
        createdAt: map['createdAt'] as int,
        updatedAt: map['updatedAt'] as int,
      );

  GroupSplit copyWith({
    int? id,
    String? name,
    int? profileId,
    int? updatedAt,
  }) =>
      GroupSplit(
        id: id ?? this.id,
        name: name ?? this.name,
        profileId: profileId ?? this.profileId,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now().millisecondsSinceEpoch,
      );
}
