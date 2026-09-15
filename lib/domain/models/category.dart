class Category {
  const Category({required this.id, required this.name, this.archived = false});

  final int id;
  final String name;
  final bool archived;

  Category copyWith({String? name, bool? archived}) =>
      Category(id: id, name: name ?? this.name, archived: archived ?? this.archived);
}
