class Category {
  const Category({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int createdAt;

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      createdAt: map['created_at'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {'id': id, 'name': name, 'created_at': createdAt};
  }
}
