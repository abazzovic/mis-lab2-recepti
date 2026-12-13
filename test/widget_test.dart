import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mis_lab2_recepti/main.dart';
import 'package:mis_lab2_recepti/models/category.dart';
import 'package:mis_lab2_recepti/models/meal_detail.dart';
import 'package:mis_lab2_recepti/models/meal_summary.dart';
import 'package:mis_lab2_recepti/services/meal_api_service.dart';

void main() {
  group('Model JSON parsing', () {
    test('Category.fromJson parses fields cleanly', () {
      final category = Category.fromJson(<String, dynamic>{
        'idCategory': '1',
        'strCategory': 'Beef',
        'strCategoryThumb': 'https://www.themealdb.com/images/category/beef.png',
        'strCategoryDescription': 'Beef is the culinary name for meat from cattle.',
      });

      expect(category.id, '1');
      expect(category.name, 'Beef');
      expect(
        category.thumbnail,
        'https://www.themealdb.com/images/category/beef.png',
      );
      expect(
        category.description,
        'Beef is the culinary name for meat from cattle.',
      );
    });

    test('MealSummary.fromJson parses id, name, and thumbnail', () {
      final summary = MealSummary.fromJson(<String, dynamic>{
        'idMeal': '52772',
        'strMeal': 'Teriyaki Chicken Casserole',
        'strMealThumb': 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
      });

      expect(summary.id, '52772');
      expect(summary.name, 'Teriyaki Chicken Casserole');
      expect(
        summary.thumbnail,
        'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
      );
    });

    test('MealDetail.fromJson extracts non-empty ingredients 1..20 and measures', () {
      final json = <String, dynamic>{
        'idMeal': '52772',
        'strMeal': 'Teriyaki Chicken Casserole',
        'strCategory': 'Chicken',
        'strArea': 'Japanese',
        'strInstructions': 'Preheat oven to 350 degrees.\r\nBake for 30 minutes.',
        'strMealThumb': 'https://example.com/meal.jpg',
        'strTags': 'Meat, Casserole, ',
        'strYoutube': 'https://www.youtube.com/watch?v=4aZr5hZXP_s',
        'strIngredient1': 'soy sauce',
        'strMeasure1': '3/4 cup',
        'strIngredient2': 'water',
        'strMeasure2': '1/2 cup',
        'strIngredient3': '  ',
        'strMeasure3': '1 tsp',
        'strIngredient4': null,
        'strMeasure4': null,
        'strIngredient20': 'ginger',
        'strMeasure20': '1 tbsp',
      };

      final detail = MealDetail.fromJson(json);

      expect(detail.id, '52772');
      expect(detail.name, 'Teriyaki Chicken Casserole');
      expect(detail.category, 'Chicken');
      expect(detail.area, 'Japanese');
      expect(detail.hasYoutubeLink, isTrue);
      expect(detail.tags, <String>['Meat', 'Casserole']);
      expect(detail.ingredients.length, 3);
      expect(detail.ingredients[0].name, 'soy sauce');
      expect(detail.ingredients[0].measure, '3/4 cup');
      expect(detail.ingredients[1].name, 'water');
      expect(detail.ingredients[1].measure, '1/2 cup');
      expect(detail.ingredients[2].name, 'ginger');
      expect(detail.ingredients[2].measure, '1 tbsp');
    });

    test('MealDetail.hasYoutubeLink is false when strYoutube is empty', () {
      final detail = MealDetail.fromJson(<String, dynamic>{
        'idMeal': '100',
        'strMeal': 'Simple Salad',
        'strCategory': 'Vegetarian',
        'strArea': 'Greek',
        'strInstructions': 'Mix everything.',
        'strMealThumb': '',
        'strYoutube': '   ',
      });

      expect(detail.hasYoutubeLink, isFalse);
      expect(detail.ingredients, isEmpty);
    });
  });

  group('MealApiService', () {
    test('searchMealsInCategory filters search.php results to selected category', () async {
      Uri? capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'meals': <Map<String, dynamic>>[
              <String, dynamic>{
                'idMeal': '1',
                'strMeal': 'Chicken Curry',
                'strCategory': 'Chicken',
                'strMealThumb': '',
              },
              <String, dynamic>{
                'idMeal': '2',
                'strMeal': 'Beef Curry',
                'strCategory': 'Beef',
                'strMealThumb': '',
              },
            ],
          }),
          200,
        );
      });

      final service = MealApiService(client: mockClient);
      final results = await service.searchMealsInCategory(
        query: 'Curry',
        category: 'Chicken',
      );

      expect(capturedUri?.path, '/api/json/v1/1/search.php');
      expect(capturedUri?.queryParameters['s'], 'Curry');
      expect(results.length, 1);
      expect(results.first.name, 'Chicken Curry');

      service.dispose();
    });
  });

  group('RecipeApp widget flows', () {
    MealApiService createMockApiService() {
      final mockClient = MockClient((request) async {
        final path = request.url.path;

        if (path.endsWith('/categories.php')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'categories': <Map<String, dynamic>>[
                <String, dynamic>{
                  'idCategory': '1',
                  'strCategory': 'Chicken',
                  'strCategoryThumb': '',
                  'strCategoryDescription': 'Delicious chicken recipes.',
                },
                <String, dynamic>{
                  'idCategory': '2',
                  'strCategory': 'Dessert',
                  'strCategoryThumb': '',
                  'strCategoryDescription': 'Sweet cakes and pastries.',
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/filter.php')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'meals': <Map<String, dynamic>>[
                <String, dynamic>{
                  'idMeal': '101',
                  'strMeal': 'Chicken Alfredo',
                  'strMealThumb': '',
                },
                <String, dynamic>{
                  'idMeal': '102',
                  'strMeal': 'Chicken Soup',
                  'strMealThumb': '',
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/search.php')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'meals': <Map<String, dynamic>>[
                <String, dynamic>{
                  'idMeal': '102',
                  'strMeal': 'Chicken Soup',
                  'strCategory': 'Chicken',
                  'strMealThumb': '',
                },
                <String, dynamic>{
                  'idMeal': '202',
                  'strMeal': 'Tomato Soup',
                  'strCategory': 'Starter',
                  'strMealThumb': '',
                },
              ],
            }),
            200,
          );
        }

        if (path.endsWith('/random.php') || path.endsWith('/lookup.php')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'meals': <Map<String, dynamic>>[
                <String, dynamic>{
                  'idMeal': '999',
                  'strMeal': 'Macedonian Tavche Gravche',
                  'strCategory': 'Vegetarian',
                  'strArea': 'Macedonian',
                  'strInstructions': 'Soak beans overnight.\nBake until golden.',
                  'strMealThumb': '',
                  'strYoutube': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
                  'strIngredient1': 'White Beans',
                  'strMeasure1': '500g',
                  'strIngredient2': 'Paprika',
                  'strMeasure2': '1 tbsp',
                },
              ],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      return MealApiService(client: mockClient);
    }

    testWidgets('Displays categories, filters by search, and opens random recipe', (
      WidgetTester tester,
    ) async {
      final apiService = createMockApiService();
      addTearDown(apiService.dispose);

      await tester.pumpWidget(RecipeApp(apiService: apiService));
      await tester.pumpAndSettle();

      // Macedonian title and random button are visible.
      expect(find.text('Категории на јадења'), findsOneWidget);
      expect(find.text('Рандом рецепт'), findsOneWidget);
      expect(find.text('Chicken'), findsOneWidget);
      expect(find.text('Dessert'), findsOneWidget);

      // Filter categories in real time.
      await tester.enterText(find.byType(TextField), 'Dess');
      await tester.pump();
      expect(find.text('Dessert'), findsOneWidget);
      expect(find.text('Chicken'), findsNothing);

      // Open Random Recipe of the Day.
      await tester.tap(find.text('Рандом рецепт'));
      await tester.pumpAndSettle();

      expect(find.text('Macedonian Tavche Gravche'), findsOneWidget);
      expect(find.text('Состојки'), findsOneWidget);
      expect(find.text('White Beans'), findsOneWidget);
      expect(find.text('500g'), findsOneWidget);
      expect(find.text('Инструкции'), findsOneWidget);
      expect(find.text('Погледни на YouTube'), findsOneWidget);
    });

    testWidgets('Navigates to category grid, searches in category, and restores grid', (
      WidgetTester tester,
    ) async {
      final apiService = createMockApiService();
      addTearDown(apiService.dispose);

      await tester.pumpWidget(RecipeApp(apiService: apiService));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chicken'));
      await tester.pumpAndSettle();

      expect(find.text('Chicken Alfredo'), findsOneWidget);
      expect(find.text('Chicken Soup'), findsOneWidget);

      // Search within category (debounced 350ms).
      await tester.enterText(find.byType(TextField), 'Soup');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('Chicken Soup'), findsOneWidget);
      expect(find.text('Tomato Soup'), findsNothing);
      expect(find.text('Chicken Alfredo'), findsNothing);

      // Clear search and restore full category grid.
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Chicken Alfredo'), findsOneWidget);
      expect(find.text('Chicken Soup'), findsOneWidget);
    });
  });
}
