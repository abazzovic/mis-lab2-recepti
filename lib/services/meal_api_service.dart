import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/category.dart';
import '../models/meal_detail.dart';
import '../models/meal_summary.dart';

/// Custom exception for TheMealDB API failures with user-friendly messages.
class MealApiException implements Exception {
  const MealApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service responsible for communicating with TheMealDB public REST API.
class MealApiService {
  MealApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _host = 'www.themealdb.com';
  static const String _basePath = '/api/json/v1/1';
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;

  /// Fetches all meal categories (`categories.php`).
  Future<List<Category>> fetchCategories() async {
    final uri = Uri.https(_host, '$_basePath/categories.php');
    final data = await _getJson(uri);
    final rawList = data['categories'];

    if (rawList is! List) {
      return const <Category>[];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Category.fromJson)
        .where((category) => category.name.isNotEmpty)
        .toList(growable: false);
  }

  /// Fetches meals belonging to [category] (`filter.php?c={category}`).
  Future<List<MealSummary>> fetchMealsByCategory(String category) async {
    final uri = Uri.https(
      _host,
      '$_basePath/filter.php',
      <String, String>{'c': category},
    );
    final data = await _getJson(uri);
    final rawList = data['meals'];

    if (rawList is! List) {
      return const <MealSummary>[];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(MealSummary.fromJson)
        .where((meal) => meal.id.isNotEmpty && meal.name.isNotEmpty)
        .toList(growable: false);
  }

  /// Searches meals by name (`search.php?s={query}`) and returns full details.
  Future<List<MealDetail>> searchMeals(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const <MealDetail>[];
    }

    final uri = Uri.https(
      _host,
      '$_basePath/search.php',
      <String, String>{'s': trimmed},
    );
    final data = await _getJson(uri);
    final rawList = data['meals'];

    if (rawList is! List) {
      return const <MealDetail>[];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(MealDetail.fromJson)
        .where((meal) => meal.id.isNotEmpty && meal.name.isNotEmpty)
        .toList(growable: false);
  }

  /// Searches meals using `search.php?s={query}` and filters results to only
  /// include meals belonging to [category].
  Future<List<MealSummary>> searchMealsInCategory({
    required String query,
    required String category,
  }) async {
    final normalizedCategory = category.trim().toLowerCase();
    final matches = await searchMeals(query);

    return matches
        .where(
          (meal) => meal.category.trim().toLowerCase() == normalizedCategory,
        )
        .map((meal) => meal.toSummary())
        .toList(growable: false);
  }

  /// Fetches full recipe details by meal [id] (`lookup.php?i={id}`).
  Future<MealDetail> fetchMealDetailById(String id) async {
    final uri = Uri.https(
      _host,
      '$_basePath/lookup.php',
      <String, String>{'i': id},
    );
    final data = await _getJson(uri);
    final rawList = data['meals'];

    if (rawList is! List || rawList.isEmpty || rawList.first is! Map<String, dynamic>) {
      throw const MealApiException('Рецептот не е пронајден.');
    }

    return MealDetail.fromJson(rawList.first as Map<String, dynamic>);
  }

  /// Fetches a random recipe of the day (`random.php`).
  Future<MealDetail> fetchRandomMeal() async {
    final uri = Uri.https(_host, '$_basePath/random.php');
    final data = await _getJson(uri);
    final rawList = data['meals'];

    if (rawList is! List || rawList.isEmpty || rawList.first is! Map<String, dynamic>) {
      throw const MealApiException('Не можеше да се вчита рандом рецепт.');
    }

    return MealDetail.fromJson(rawList.first as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(_timeout);

      if (response.statusCode != 200) {
        throw MealApiException(
          'Серверот врати грешка (${response.statusCode}). Обидете се повторно.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const MealApiException('Неочекуван формат на податоци од серверот.');
      }

      return decoded;
    } on TimeoutException {
      throw const MealApiException(
        'Барањето истече. Проверете ја интернет конекцијата и обидете се повторно.',
      );
    } on MealApiException {
      rethrow;
    } on FormatException {
      throw const MealApiException('Грешка при обработка на податоците.');
    } catch (_) {
      throw const MealApiException(
        'Нема интернет конекција или серверот не е достапен.',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}
