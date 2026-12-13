/// Represents a lightweight meal item returned by category filter endpoints
/// (`filter.php?c=...`) or derived from search results.
class MealSummary {
  const MealSummary({
    required this.id,
    required this.name,
    required this.thumbnail,
  });

  final String id;
  final String name;
  final String thumbnail;

  factory MealSummary.fromJson(Map<String, dynamic> json) {
    return MealSummary(
      id: (json['idMeal'] ?? '').toString().trim(),
      name: (json['strMeal'] ?? '').toString().trim(),
      thumbnail: (json['strMealThumb'] ?? '').toString().trim(),
    );
  }
}
