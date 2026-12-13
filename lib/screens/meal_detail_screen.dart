import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/meal_detail.dart';
import '../services/meal_api_service.dart';
import '../widgets/ingredient_row.dart';
import '../widgets/recipe_network_image.dart';
import '../widgets/state_views.dart';

/// Displays the full recipe details: hero image, title, metadata badges,
/// ingredients with measurements, instructions, and optional YouTube link.
class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({
    super.key,
    this.mealId,
    this.initialMeal,
    this.mealTitle,
    this.mealThumbnail,
    required this.apiService,
    this.isRandomRecipe = false,
  }) : assert(
          mealId != null || initialMeal != null,
          'Either mealId or initialMeal must be provided.',
        );

  final String? mealId;
  final MealDetail? initialMeal;
  final String? mealTitle;
  final String? mealThumbnail;
  final MealApiService apiService;
  final bool isRandomRecipe;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  MealDetail? _meal;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialMeal != null) {
      _meal = widget.initialMeal;
    } else {
      _loadMealDetail();
    }
  }

  Future<void> _loadMealDetail() async {
    final id = widget.mealId;
    if (id == null || id.isEmpty) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final meal = await widget.apiService.fetchMealDetailById(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _meal = meal;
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
        _errorMessage = 'Настана грешка при вчитување на рецептот.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openYoutubeLink(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      _showSnackBar('YouTube линкот не е валиден.');
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnackBar('Не можеше да се отвори YouTube линкот.');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('Не можеше да се отвори YouTube линкот.');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<String> _formatInstructionParagraphs(String rawInstructions) {
    return rawInstructions
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _meal == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.mealTitle ?? 'Рецепт'),
        ),
        body: const LoadingStateView(
          message: 'Се вчитува рецептот...',
        ),
      );
    }

    if (_errorMessage != null && _meal == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.mealTitle ?? 'Рецепт'),
        ),
        body: ErrorStateView(
          message: _errorMessage!,
          onRetry: _loadMealDetail,
        ),
      );
    }

    final meal = _meal;
    if (meal == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Рецепт')),
        body: const EmptyStateView(
          title: 'Рецептот не е пронајден',
          icon: Icons.restaurant_menu_rounded,
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final instructionParagraphs = _formatInstructionParagraphs(meal.instructions);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            stretch: true,
            backgroundColor: colorScheme.surface,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.45),
                child: IconButton(
                  tooltip: 'Назад',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'meal-image-${meal.id}',
                    child: RecipeNetworkImage(
                      imageUrl: meal.thumbnail.isNotEmpty
                          ? meal.thumbnail
                          : (widget.mealThumbnail ?? ''),
                      fit: BoxFit.cover,
                      fallbackIconSize: 56,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66000000),
                          Color(0x00000000),
                          Color(0x99000000),
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.isRandomRecipe) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Рандом рецепт на денот',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        meal.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                          height: 1.2,
                        ),
                      ),
                      if (meal.category.isNotEmpty ||
                          meal.area.isNotEmpty ||
                          meal.tags.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (meal.category.isNotEmpty)
                              _MetadataBadge(
                                icon: Icons.restaurant_menu_rounded,
                                label: meal.category,
                                backgroundColor: colorScheme.primaryContainer
                                    .withValues(alpha: 0.7),
                                foregroundColor: colorScheme.onPrimaryContainer,
                              ),
                            if (meal.area.isNotEmpty)
                              _MetadataBadge(
                                icon: Icons.public_rounded,
                                label: meal.area,
                                backgroundColor: colorScheme.secondaryContainer
                                    .withValues(alpha: 0.8),
                                foregroundColor:
                                    colorScheme.onSecondaryContainer,
                              ),
                            for (final tag in meal.tags)
                              _MetadataBadge(
                                icon: Icons.tag_rounded,
                                label: tag,
                                backgroundColor: colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.7),
                                foregroundColor: colorScheme.onSurfaceVariant,
                              ),
                          ],
                        ),
                      ],
                      if (meal.hasYoutubeLink) ...[
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openYoutubeLink(meal.youtubeUrl),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFD32F2F),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.play_circle_fill_rounded),
                            label: const Text(
                              'Погледни на YouTube',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 26),
                      _SectionHeader(
                        icon: Icons.shopping_basket_rounded,
                        title: 'Состојки',
                        trailing: meal.ingredients.isNotEmpty
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer
                                      .withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${meal.ingredients.length}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 10),
                      if (meal.ingredients.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Нема наведени состојки за овој рецепт.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      else
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              children: [
                                for (var i = 0;
                                    i < meal.ingredients.length;
                                    i++) ...[
                                  IngredientRow(
                                    ingredient: meal.ingredients[i],
                                  ),
                                  if (i < meal.ingredients.length - 1)
                                    Divider(
                                      height: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.45),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 26),
                      const _SectionHeader(
                        icon: Icons.menu_book_rounded,
                        title: 'Инструкции',
                      ),
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: instructionParagraphs.isEmpty
                              ? Text(
                                  'Нема достапни инструкции за подготовка.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (var i = 0;
                                        i < instructionParagraphs.length;
                                        i++) ...[
                                      Text(
                                        instructionParagraphs[i],
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          height: 1.65,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                      if (i < instructionParagraphs.length - 1)
                                        const SizedBox(height: 12),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 22, color: colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _MetadataBadge extends StatelessWidget {
  const _MetadataBadge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: foregroundColor,
                ),
          ),
        ],
      ),
    );
  }
}
