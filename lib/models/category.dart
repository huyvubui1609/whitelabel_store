class Category {
  final String id;
  final String name;
  final String icon;
  final String? description;

  const Category({
    required this.id,
    required this.name,
    this.icon = 'category',
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'description': description,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      icon: map['icon'] ?? 'category',
      description: map['description'],
    );
  }
}
