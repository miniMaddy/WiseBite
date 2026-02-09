import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/screens/onboarding/medical_conditions_screen.dart';

class HealthProfileScreen extends StatefulWidget {
  const HealthProfileScreen({Key? key}) : super(key: key);

  @override
  State<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends State<HealthProfileScreen> {
  String? _selectedHealthGoal;
  final Set<String> _selectedDietaryPreferences = {};
  final TextEditingController _allergiesController = TextEditingController();
  final TextEditingController _calorieController = TextEditingController();

  final List<String> _healthGoals = [
    'Weight Loss',
    'Muscle Gain',
    'Maintain',
    'General Health',
  ];

  final List<String> _dietaryOptions = [
    'Vegetarian',
    'Vegan',
    'Keto',
    'Low-Carb',
    'Gluten-Free',
  ];

  @override
  void dispose() {
    _allergiesController.dispose();
    _calorieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Profile'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Let's personalize your experience",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),

            // Health Goal
            Text(
              'Health Goal',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ..._healthGoals.map((goal) {
              return RadioListTile<String>(
                title: Text(goal),
                value: goal.toLowerCase().replaceAll(' ', '_'),
                groupValue: _selectedHealthGoal,
                onChanged: (value) {
                  setState(() {
                    _selectedHealthGoal = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              );
            }),
            const SizedBox(height: 24),

            // Dietary Preferences
            Text(
              'Dietary Preferences',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ..._dietaryOptions.map((option) {
              final value = option.toLowerCase().replaceAll('-', '_');
              return CheckboxListTile(
                title: Text(option),
                value: _selectedDietaryPreferences.contains(value),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedDietaryPreferences.add(value);
                    } else {
                      _selectedDietaryPreferences.remove(value);
                    }
                  });
                },
                contentPadding: EdgeInsets.zero,
              );
            }),
            const SizedBox(height: 24),

            // Allergies
            Text(
              'Allergies (comma-separated)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _allergiesController,
              decoration: InputDecoration(
                hintText: 'e.g., peanuts, dairy, shellfish',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Daily Calorie Target
            Text(
              'Daily Calorie Target (Optional)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _calorieController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g., 2000',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Next Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                onPressed: _selectedHealthGoal == null
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => MedicalConditionsScreen(
                              healthGoal: _selectedHealthGoal!,
                              dietaryPreferences: _selectedDietaryPreferences.toList(),
                              allergies: _allergiesController.text
                                  .split(',')
                                  .map((e) => e.trim())
                                  .where((e) => e.isNotEmpty)
                                  .toList(),
                              dailyCalorieTarget: _calorieController.text.isEmpty
                                  ? null
                                  : int.tryParse(_calorieController.text),
                            ),
                          ),
                        );
                      },
                child: const Text('Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
