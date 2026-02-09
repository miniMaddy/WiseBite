import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/recipe_provider.dart';
import 'package:wisebite_app/providers/inventory_provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/services/api_service.dart';
import 'package:wisebite_app/models/recipe.dart';
import 'package:wisebite_app/screens/recipe_detail_screen.dart';

class RecipeSuggestionsScreen extends StatefulWidget {
  const RecipeSuggestionsScreen({Key? key}) : super(key: key);

  @override
  State<RecipeSuggestionsScreen> createState() =>
      _RecipeSuggestionsScreenState();
}

class _RecipeSuggestionsScreenState extends State<RecipeSuggestionsScreen> {
  String _selectedMealType = 'all';
  bool _isLoading = false;

  final List<String> _mealTypes = ['all', 'breakfast', 'lunch', 'dinner', 'quick'];

  @override
  void initState() {
    super.initState();
    _loadRecipeSuggestions();
  }

  Future<void> _loadRecipeSuggestions() async {
    setState(() => _isLoading = true);

    try {
      final inventoryProvider = context.read<InventoryProvider>();
      final userProvider = context.read<UserProvider>();
      final recipeProvider = context.read<RecipeProvider>();

      final userProfile = userProvider.userProfile;
      if (userProfile == null) {
        throw Exception('User profile not found');
      }

      final inventory = inventoryProvider.getInventoryForApi();

      final result = await ApiService.instance.suggestRecipes(
        inventory: inventory,
        mealType: _selectedMealType,
        userProfile: userProfile,
        maxPrepTime: _selectedMealType == 'quick' ? 15 : null,
      );

      final recipes = result['recipes'] as List<dynamic>? ?? [];
      final recipeList = recipes
          .map((r) => Recipe(
                id: r['id'] ?? '',
                name: r['name'] ?? '',
                description: r['description'],
                prepTimeMinutes: r['prep_time'] ?? 0,
                servings: r['servings'] ?? 1,
                totalCalories: (r['total_calories'] ?? 0).toDouble(),
                protein: (r['protein'] ?? 0).toDouble(),
                carbs: (r['carbs'] ?? 0).toDouble(),
                fat: (r['fat'] ?? 0).toDouble(),
                imageUrl: r['image_url'],
                ingredients: (r['ingredients'] as List<dynamic>?)
                        ?.map((ing) => RecipeIngredient(
                              name: ing['name'] ?? '',
                              quantity: (ing['quantity'] ?? 0).toDouble(),
                              unit: ing['unit'] ?? '',
                            ))
                        .toList() ??
                    [],
                instructions: (r['instructions'] as List<dynamic>?)
                        ?.map((i) => i.toString())
                        .toList() ??
                    [],
                mealType: r['meal_type'] ?? 'lunch',
                youtubeSearchQuery: r['youtube_search_query'],
                createdAt: DateTime.now(),
              ))
          .toList();

      await recipeProvider.setSuggestedRecipes(recipeList);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('API Error: ${e.message}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading recipes: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Ideas'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Meal Type Filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: _mealTypes.map((type) {
                final isSelected = _selectedMealType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(type.toUpperCase()),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedMealType = type;
                      });
                      _loadRecipeSuggestions();
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // Recipes List
          Expanded(
            child: Consumer<RecipeProvider>(
              builder: (context, recipeProvider, _) {
                final recipes = recipeProvider.suggestedRecipes;

                if (_isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (recipes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.restaurant,
                          size: 64,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No recipes found',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add more ingredients to get recipe suggestions',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: recipes.length,
                  itemBuilder: (context, index) {
                    final recipe = recipes[index];
                    return _buildRecipeCard(context, recipe);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(BuildContext context, Recipe recipe) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => RecipeDetailScreen(recipe: recipe),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipe Image
            if (recipe.imageUrl != null)
              Image.network(
                recipe.imageUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 200,
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: Icon(Icons.image_not_supported),
                    ),
                  );
                },
              )
            else
              Container(
                height: 200,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.restaurant),
                ),
              ),

            // Recipe Info
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Quick Info Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildInfoChip(
                        context,
                        icon: Icons.schedule,
                        label: '${recipe.prepTimeMinutes}m',
                      ),
                      _buildInfoChip(
                        context,
                        icon: Icons.local_dining,
                        label: '${recipe.servings} servings',
                      ),
                      _buildInfoChip(
                        context,
                        icon: Icons.local_fire_department,
                        label: '${recipe.totalCalories.toStringAsFixed(0)} cal',
                        highlight: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Macros
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'P: ${recipe.protein.toStringAsFixed(1)}g',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        'C: ${recipe.carbs.toStringAsFixed(1)}g',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        'F: ${recipe.fat.toStringAsFixed(1)}g',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: highlight
                ? Theme.of(context).colorScheme.onPrimaryContainer
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: highlight
                      ? Theme.of(context).colorScheme.onPrimaryContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
