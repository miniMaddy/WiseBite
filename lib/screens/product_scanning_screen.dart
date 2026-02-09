import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/inventory_provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/services/api_service.dart';
import 'package:wisebite_app/utils/image_processor.dart';
import 'package:wisebite_app/models/ingredient.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';

class ProductScanningScreen extends StatefulWidget {
  const ProductScanningScreen({Key? key}) : super(key: key);

  @override
  State<ProductScanningScreen> createState() => _ProductScanningScreenState();
}

class _ProductScanningScreenState extends State<ProductScanningScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  String? _selectedImagePath;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _analysisResult;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Product'),
        elevation: 0,
      ),
      body: _selectedImagePath == null
          ? _buildCameraView()
          : _isAnalyzing
              ? _buildAnalyzingView()
              : _errorMessage != null
                  ? _buildErrorView()
                  : _analysisResult == null
                      ? _buildAnalyzingView()
                      : _buildResultsView(),
    );
  }

  Widget _buildCameraView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.camera_alt,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Scan a Product',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Take a photo of the product packaging to extract ingredients',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: 200,
            height: 56,
            child: FilledButton.icon(
              onPressed: _captureImage,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Photo'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 200,
            height: 56,
            child: OutlinedButton.icon(
              onPressed: _pickImageFromGallery,
              icon: const Icon(Icons.image),
              label: const Text('Choose from Gallery'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_selectedImagePath != null)
            Image.file(
              File(_selectedImagePath!),
              height: 200,
              width: 200,
              fit: BoxFit.cover,
            ),
          const SizedBox(height: 40),
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            'Analyzing product...',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 24),
          Text(
            'Analysis Failed',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              _errorMessage ?? 'Unknown error occurred',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 200,
            height: 56,
            child: FilledButton(
              onPressed: () {
                setState(() {
                  _selectedImagePath = null;
                  _analysisResult = null;
                  _errorMessage = null;
                });
              },
              child: const Text('Try Again'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsView() {
    final result = _analysisResult!;
    final ingredients = result['ingredients'] as List<dynamic>? ?? [];
    final productName = result['product_name'] ?? 'Unknown Product';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(_selectedImagePath!),
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 24),

          // Product Name
          Text(
            'Product',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            productName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 24),

          // Nutrition Summary
          if (result['total_calories'] != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNutritionSummary(
                    label: 'Calories',
                    value: '${result['total_calories'].toStringAsFixed(0)}',
                  ),
                  _buildNutritionSummary(
                    label: 'Protein',
                    value: '${result['total_protein']?.toStringAsFixed(1) ?? '0'}g',
                  ),
                  _buildNutritionSummary(
                    label: 'Carbs',
                    value: '${result['total_carbs']?.toStringAsFixed(1) ?? '0'}g',
                  ),
                  _buildNutritionSummary(
                    label: 'Fat',
                    value: '${result['total_fat']?.toStringAsFixed(1) ?? '0'}g',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),

          // Ingredients
          Text(
            'Ingredients (${ingredients.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          if (ingredients.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  'No ingredients found',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ingredients.length,
              itemBuilder: (context, index) {
                final ingredient = ingredients[index] as Map<String, dynamic>;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ingredient['name'] ?? 'Unknown',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${ingredient['quantity'] ?? 0} ${ingredient['unit'] ?? ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              '${(ingredient['calories'] ?? 0).toStringAsFixed(0)} cal',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'P: ${(ingredient['protein'] ?? 0).toStringAsFixed(1)}g',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            Text(
                              'C: ${(ingredient['carbs'] ?? 0).toStringAsFixed(1)}g',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            Text(
                              'F: ${(ingredient['fat'] ?? 0).toStringAsFixed(1)}g',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 24),

          // Warnings
          if (result['warnings'] != null && (result['warnings'] as List).isNotEmpty)
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (result['warnings'] as List).join(', '),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),

          // Action Buttons
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: _addIngredientsToInventory,
              child: const Text('Add to Inventory'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  _selectedImagePath = null;
                  _analysisResult = null;
                  _errorMessage = null;
                });
              },
              child: const Text('Scan Another Product'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionSummary({
    required String label,
    required String value,
  }) {
    return Column(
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
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }

  Future<void> _captureImage() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImagePath = photo.path;
          _errorMessage = null;
        });
        await _analyzeProduct();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImagePath = photo.path;
          _errorMessage = null;
        });
        await _analyzeProduct();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _analyzeProduct() async {
    if (_selectedImagePath == null) return;

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      // Compress image
      final compressedImage = await ImageProcessor.compressImage(_selectedImagePath!);

      // Get user context
      final userProvider = context.read<UserProvider>();
      final userProfile = userProvider.userProfile;

      if (userProfile == null) {
        throw Exception('User profile not found. Please complete onboarding first.');
      }

      // Call backend API
      final result = await ApiService.instance.analyzeProduct(
        imageBase64: compressedImage,
        userContext: userProfile,
      );

      setState(() {
        _analysisResult = result;
        _isAnalyzing = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _isAnalyzing = false;
        _errorMessage = e.message;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('API Error: ${e.message}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _errorMessage = 'Failed to analyze product: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _addIngredientsToInventory() async {
    if (_analysisResult == null) return;

    try {
      final ingredients = _analysisResult!['ingredients'] as List<dynamic>? ?? [];
      final inventoryProvider = context.read<InventoryProvider>();

      final ingredientsList = <Ingredient>[];
      for (var ing in ingredients) {
        final ingredient = Ingredient(
          id: const Uuid().v4(),
          name: ing['name'] ?? 'Unknown',
          category: _categorizeIngredient(ing['name'] ?? ''),
          quantity: (ing['quantity'] ?? 0).toDouble(),
          unit: ing['unit'] ?? 'g',
          calories: (ing['calories'] ?? 0).toDouble(),
          protein: (ing['protein'] ?? 0).toDouble(),
          carbs: (ing['carbs'] ?? 0).toDouble(),
          fat: (ing['fat'] ?? 0).toDouble(),
          addedAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(days: 7)),
        );
        ingredientsList.add(ingredient);
      }

      await inventoryProvider.addMultipleIngredients(ingredientsList);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${ingredientsList.length} ingredients to inventory'),
            duration: const Duration(seconds: 2),
          ),
        );

        // Navigate back
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding ingredients: $e')),
        );
      }
    }
  }

  String _categorizeIngredient(String name) {
    name = name.toLowerCase();

    if (name.contains('chicken') ||
        name.contains('beef') ||
        name.contains('fish') ||
        name.contains('meat') ||
        name.contains('egg') ||
        name.contains('protein')) {
      return 'Proteins';
    } else if (name.contains('milk') ||
        name.contains('cheese') ||
        name.contains('yogurt') ||
        name.contains('dairy')) {
      return 'Dairy';
    } else if (name.contains('rice') ||
        name.contains('wheat') ||
        name.contains('grain') ||
        name.contains('bread') ||
        name.contains('pasta')) {
      return 'Grains';
    } else if (name.contains('apple') ||
        name.contains('banana') ||
        name.contains('orange') ||
        name.contains('fruit')) {
      return 'Fruits';
    } else if (name.contains('carrot') ||
        name.contains('broccoli') ||
        name.contains('spinach') ||
        name.contains('vegetable')) {
      return 'Vegetables';
    } else {
      return 'Other';
    }
  }
}
