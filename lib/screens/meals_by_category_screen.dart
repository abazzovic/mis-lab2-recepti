import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/meal_summary.dart';
import '../services/meal_api_service.dart';
import '../widgets/meal_grid_card.dart';
import '../widgets/recipe_search_bar.dart';
import '../widgets/state_views.dart';
import 'meal_detail_screen.dart';

/// Displays meals belonging to a selected category in a 2-column GridView,
/// with search powered by `search.php?s={query}` filtered to this category.
class MealsByCategoryScreen extends StatefulWidget {
  const MealsByCategoryScreen({
    super.key,
    required this.categoryName,
    required this.apiService,
  });

  final String categoryName;
  final MealApiService apiService;

  @override
  State<MealsByCategoryScreen> createState() => _MealsByCategoryScreenState();
}

class _MealsByCategoryScreenState extends State<MealsByCategoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  List<MealSummary> _categoryMeals = const <MealSummary>[];
  List<MealSummary> _displayedMeals = const <MealSummary>[];

  bool _isInitialLoading = true;
  bool _isSearching = false;
  String? _errorMessage;
  String? _searchErrorMessage;
  int _searchRequestCounter = 0;

  bool get _hasActiveQuery => _searchController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadCategoryMeals();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategoryMeals() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
    });

    try {
      final meals = await widget.apiService.fetchMealsByCategory(
        widget.categoryName,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _categoryMeals = meals;
        if (!_hasActiveQuery) {
          _displayedMeals = meals;
        }
        _isInitialLoading = false;
      });

      if (_hasActiveQuery) {
        await _executeSearch(_searchController.text.trim());
      }
    } on MealApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = error.message;
        _isInitialLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Настана грешка при вчитување на јадењата.';
        _isInitialLoading = false;
      });
    }
  }

  void _onSearchChanged(String rawQuery) {
    _debounce?.cancel();
    final trimmed = rawQuery.trim();

    if (trimmed.isEmpty) {
      _searchRequestCounter++;
      setState(() {
        _isSearching = false;
        _searchErrorMessage = null;
        _displayedMeals = _categoryMeals;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchErrorMessage = null;
    });

    _debounce = Timer(const Duration(milliseconds: 350), () {
      _executeSearch(trimmed);
    });
  }

  Future<void> _executeSearch(String query) async {
    final requestId = ++_searchRequestCounter;

    setState(() {
      _isSearching = true;
      _searchErrorMessage = null;
    });

    try {
      final results = await widget.apiService.searchMealsInCategory(
        query: query,
        category: widget.categoryName,
      );

      if (!mounted || requestId != _searchRequestCounter) {
        return;
      }

      setState(() {
        _displayedMeals = results;
        _isSearching = false;
      });
    } on MealApiException catch (error) {
      if (!mounted || requestId != _searchRequestCounter) {
        return;
      }
      setState(() {
        _searchErrorMessage = error.message;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || requestId != _searchRequestCounter) {
        return;
      }
      setState(() {
        _searchErrorMessage = 'Настана грешка при пребарувањето.';
        _isSearching = false;
      });
    }
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchRequestCounter++;
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _searchErrorMessage = null;
      _displayedMeals = _categoryMeals;
    });
  }

  void _openMealDetail(MealSummary meal) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MealDetailScreen(
          mealId: meal.id,
          mealTitle: meal.name,
          mealThumbnail: meal.thumbnail,
          apiService: widget.apiService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: RecipeSearchBar(
                  controller: _searchController,
                  hintText: 'Пребарај јадење...',
                  isLoading: _isSearching,
                  onChanged: _onSearchChanged,
                  onClear: _clearSearch,
                ),
              ),
              if (!_isInitialLoading &&
                  _errorMessage == null &&
                  _searchErrorMessage == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        _hasActiveQuery
                            ? 'Резултати од пребарување: ${_displayedMeals.length}'
                            : 'Вкупно јадења: ${_displayedMeals.length}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
    if (_isInitialLoading) {
      return const LoadingStateView(
        message: 'Се вчитуваат јадењата...',
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadCategoryMeals,
      );
    }

    if (_searchErrorMessage != null) {
      return ErrorStateView(
        message: _searchErrorMessage!,
        onRetry: () => _executeSearch(_searchController.text.trim()),
      );
    }

    if (_isSearching && _displayedMeals.isEmpty) {
      return const LoadingStateView(
        message: 'Се пребаруваат јадења...',
      );
    }

    if (_displayedMeals.isEmpty) {
      return EmptyStateView(
        title: _hasActiveQuery
            ? 'Нема пронајдени јадења'
            : 'Нема јадења во оваа категорија',
        subtitle: _hasActiveQuery
            ? 'Нема резултати за „${_searchController.text.trim()}“ во категоријата ${widget.categoryName}.'
            : 'Обидете се да изберете друга категорија.',
        actionLabel: _hasActiveQuery ? 'Прикажи ги сите јадења' : null,
        onAction: _hasActiveQuery ? _clearSearch : null,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCategoryMeals,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.82,
        ),
        itemCount: _displayedMeals.length,
        itemBuilder: (context, index) {
          final meal = _displayedMeals[index];
          return MealGridCard(
            meal: meal,
            onTap: () => _openMealDetail(meal),
          );
        },
      ),
    );
  }
}
