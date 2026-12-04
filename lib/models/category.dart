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
}
