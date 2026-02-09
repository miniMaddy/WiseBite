import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wisebite_app/models/recipe.dart';
import 'package:wisebite_app/providers/meal_history_provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/services/meal_logging_service.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({
    Key? key,
    required this.recipe,
  }) : super(key: key);

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool _isLoggingMeal = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipe Image
            if (widget.recipe.imageUrl != null)
              Image.network(
                widget.recipe.imageUrl!,
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 250,
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: Icon(Icons.image_not_supported),
                    ),
                  );
                },
              )
            else
              Container(
                height: 250,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.restaurant, size: 64),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recipe Title
                  Text(
                    widget.recipe.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Quick Info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoCard(
                        context,
                        icon: Icons.schedule,
                        value: '${widget.recipe.prepTimeMinutes}m',
                        label: 'Prep Time',
                      ),
                      _buildInfoCard(
                        context,
                        icon: Icons.local_dining,
                        value: '${widget.recipe.servings}',
                        label: 'Servings',
                      ),
                      _buildInfoCard(
                        context,
                        icon: Icons.local_fire_department,
                        value: '${widget.recipe.totalCalories.toStringAsFixed(0)}',
                        label: 'Calories',
                        highlight: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Nutrition Info
                  _buildSectionTitle(context, 'Nutrition (per serving)'),
                  const SizedBox(height: 12),
                  _buildNutritionGrid(),
                  const SizedBox(height: 24),

                  // Ingredients
                  _buildSectionTitle(context, 'Ingredients'),
                  const SizedBox(height: 12),
                  ..._buildIngredientsList(),
                  const SizedBox(height: 24),

                  // Instructions
                  _buildSectionTitle(context, 'Instructions'),
                  const SizedBox(height: 12),
                  ..._buildInstructionsList(context),
                  const SizedBox(height: 24),

                  // YouTube Link
                  if (widget.recipe.youtubeSearchQuery != null)
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: OutlinedButton.icon(
                            onPressed: _openYoutubeSearch,
                            icon: const Icon(Icons.play_circle),
                            label: const Text('Watch on YouTube'),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),

                  // Log Meal Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _isLoggingMeal ? null : _logMeal,
                      child: _isLoggingMeal
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Log as Meal'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: highlight
                ? Theme.of(context).colorScheme.onPrimaryContainer
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: highlight
                      ? Theme.of(context).colorScheme.onPrimaryContainer
                      : null,
                ),
          ),
          const SizedBox(height: 4),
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

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _buildNutritionGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildNutritionItem('Protein', '${widget.recipe.protein.toStringAsFixed(1)}g'),
        _buildNutritionItem('Carbs', '${widget.recipe.carbs.toStringAsFixed(1)}g'),
        _buildNutritionItem('Fat', '${widget.recipe.fat.toStringAsFixed(1)}g'),
        _buildNutritionItem('Total Cal', '${widget.recipe.totalCalories.toStringAsFixed(0)}'),
      ],
    );
  }

  Widget _buildNutritionItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildIngredientsList() {
    return widget.recipe.ingredients.map((ingredient) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.check, size: 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${ingredient.quantity} ${ingredient.unit} ${ingredient.name}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildInstructionsList(BuildContext context) {
    return widget.recipe.instructions.asMap().entries.map((entry) {
      final index = entry.key + 1;
      final instruction = entry.value;

      return Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                instruction,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Future<void> _openYoutubeSearch() async {
    if (widget.recipe.youtubeSearchQuery == null) return;

    final query = Uri.encodeComponent(widget.recipe.youtubeSearchQuery!);
    final url = 'https://www.youtube.com/results?search_query=$query';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening YouTube: $e')),
        );
      }
    }
  }

  Future<void> _logMeal() async {
    setState(() => _isLoggingMeal = true);

    try {
      final mealHistoryProvider = context.read<MealHistoryProvider>();
      final userProvider = context.read<UserProvider>();
      final mealLoggingService = MealLoggingService.instance;

      await mealHistoryProvider.addMeal(
        name: widget.recipe.name,
        mealType: widget.recipe.mealType,
        calories: widget.recipe.totalCalories,
        protein: widget.recipe.protein,
        carbs: widget.recipe.carbs,
        fat: widget.recipe.fat,
        recipeId: widget.recipe.id,
      );

      final userProfile = userProvider.userProfile;
      if (userProfile != null) {
        final recentMeals = mealHistoryProvider.getTodaysMeals()
            .map((meal) => {
                  'meal': meal.mealType,
                  'name': meal.name,
                  'calories': meal.calories,
                  'protein': meal.protein,
                  'carbs': meal.carbs,
                  'fat': meal.fat,
                  'timestamp': meal.loggedAt.toIso8601String(),
                })
            .toList();

        await mealLoggingService.logMealAndGenerateNudges(
          mealName: widget.recipe.name,
          mealType: widget.recipe.mealType,
          calories: widget.recipe.totalCalories,
          protein: widget.recipe.protein,
          carbs: widget.recipe.carbs,
          fat: widget.recipe.fat,
          userProfile: userProfile,
          recentMealHistory: recentMeals,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meal logged successfully!'),
            duration: Duration(seconds: 2),
          ),
        );

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error logging meal: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoggingMeal = false);
      }
    }
  }
}
