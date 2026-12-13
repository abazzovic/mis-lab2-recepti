import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../services/meal_api_service.dart';
import '../widgets/category_card.dart';
import '../widgets/recipe_search_bar.dart';
import '../widgets/state_views.dart';
import 'meal_detail_screen.dart';
import 'meals_by_category_screen.dart';

/// Home screen displaying all meal categories with real-time search filtering
/// and a Random Recipe of the Day action in the AppBar.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({
    super.key,
    required this.apiService,
  });

  final MealApiService apiService;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Category> _categories = const <Category>[];
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isLoadingRandom = false;
  String? _errorMessage;

  List<Category> get _filteredCategories {
    final normalized = _searchQuery.trim().toLowerCase();
    if (normalized.isEmpty) {
      return _categories;
    }
    return _categories
        .where((category) => category.name.toLowerCase().contains(normalized))
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final categories = await widget.apiService.fetchCategories();
      if (!mounted) {
        return;
      }
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } on MealApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Настана грешка при вчитување на категориите.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openRandomRecipe() async {
    if (_isLoadingRandom) {
      return;
    }

    setState(() {
      _isLoadingRandom = true;
    });

    try {
      final randomMeal = await widget.apiService.fetchRandomMeal();
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingRandom = false;
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MealDetailScreen(
            initialMeal: randomMeal,
            apiService: widget.apiService,
            isRandomRecipe: true,
          ),
        ),
      );
    } on MealApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingRandom = false;
      });
      _showSnackBar(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingRandom = false;
      });
      _showSnackBar('Не можеше да се вчита рандом рецепт.');
    }
  }

  void _openCategoryMeals(Category category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MealsByCategoryScreen(
          categoryName: category.name,
          apiService: widget.apiService,
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Категории на јадења'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Рандом рецепт на денот',
              child: FilledButton.tonalIcon(
                onPressed: _isLoadingRandom ? null : _openRandomRecipe,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                icon: _isLoadingRandom
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('Рандом рецепт'),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: RecipeSearchBar(
                  controller: _searchController,
                  hintText: 'Пребарај категорија...',
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingStateView(
        message: 'Се вчитуваат категориите...',
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadCategories,
      );
    }

    final categories = _filteredCategories;

    if (categories.isEmpty) {
      final hasQuery = _searchQuery.trim().isNotEmpty;
      return EmptyStateView(
        title: hasQuery
            ? 'Нема пронајдени категории'
            : 'Нема достапни категории',
        subtitle: hasQuery
            ? 'Обидете се со друг поим за пребарување.'
            : 'Обидете се повторно подоцна.',
        actionLabel: hasQuery ? 'Исчисти пребарување' : null,
        onAction: hasQuery
            ? () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              }
            : null,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCategories,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
          return CategoryCard(
            category: category,
            onTap: () => _openCategoryMeals(category),
          );
        },
      ),
    );
  }
}
