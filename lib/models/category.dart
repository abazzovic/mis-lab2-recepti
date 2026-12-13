/// Represents a meal category returned by TheMealDB API (`categories.php`).
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.thumbnail,
    required this.description,
  });

  final String id;
  final String name;
  final String thumbnail;
  final String description;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: (json['idCategory'] ?? '').toString().trim(),
      name: (json['strCategory'] ?? '').toString().trim(),
      thumbnail: (json['strCategoryThumb'] ?? '').toString().trim(),
      description: (json['strCategoryDescription'] ?? '').toString().trim(),
    );
  }
}
