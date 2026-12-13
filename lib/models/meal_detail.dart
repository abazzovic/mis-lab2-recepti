import 'meal_summary.dart';

/// Represents a single ingredient paired with its measurement.
class Ingredient {
  const Ingredient({
    required this.name,
    required this.measure,
  });

  final String name;
  final String measure;
}

/// Represents full recipe details returned by TheMealDB API
/// (`lookup.php?i=...`, `random.php`, and `search.php?s=...`).
class MealDetail {
  const MealDetail({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.instructions,
    required this.thumbnail,
    required this.youtubeUrl,
    required this.sourceUrl,
    required this.tags,
    required this.ingredients,
  });

  final String id;
  final String name;
  final String category;
  final String area;
  final String instructions;
  final String thumbnail;
  final String youtubeUrl;
  final String sourceUrl;
  final List<String> tags;
  final List<Ingredient> ingredients;

  bool get hasYoutubeLink => youtubeUrl.isNotEmpty;

  MealSummary toSummary() {
    return MealSummary(
      id: id,
      name: name,
      thumbnail: thumbnail,
    );
  }

  factory MealDetail.fromJson(Map<String, dynamic> json) {
    final ingredients = <Ingredient>[];

    for (var i = 1; i <= 20; i++) {
      final rawName = json['strIngredient$i']?.toString().trim() ?? '';
      final rawMeasure = json['strMeasure$i']?.toString().trim() ?? '';

      if (rawName.isNotEmpty) {
        ingredients.add(
          Ingredient(
            name: rawName,
            measure: rawMeasure,
          ),
        );
      }
    }

    final rawTags = json['strTags']?.toString().trim() ?? '';
    final parsedTags = rawTags.isEmpty
        ? const <String>[]
        : rawTags
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList(growable: false);

    return MealDetail(
      id: (json['idMeal'] ?? '').toString().trim(),
      name: (json['strMeal'] ?? '').toString().trim(),
      category: (json['strCategory'] ?? '').toString().trim(),
      area: (json['strArea'] ?? '').toString().trim(),
      instructions: (json['strInstructions'] ?? '').toString().trim(),
      thumbnail: (json['strMealThumb'] ?? '').toString().trim(),
      youtubeUrl: (json['strYoutube'] ?? '').toString().trim(),
      sourceUrl: (json['strSource'] ?? '').toString().trim(),
      tags: parsedTags,
      ingredients: List<Ingredient>.unmodifiable(ingredients),
    );
  }
}
