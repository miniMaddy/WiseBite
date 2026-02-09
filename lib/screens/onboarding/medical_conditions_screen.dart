import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/screens/onboarding/confirmation_screen.dart';

class MedicalConditionsScreen extends StatefulWidget {
  final String healthGoal;
  final List<String> dietaryPreferences;
  final List<String> allergies;
  final int? dailyCalorieTarget;

  const MedicalConditionsScreen({
    Key? key,
    required this.healthGoal,
    required this.dietaryPreferences,
    required this.allergies,
    this.dailyCalorieTarget,
  }) : super(key: key);

  @override
  State<MedicalConditionsScreen> createState() =>
      _MedicalConditionsScreenState();
}

class _MedicalConditionsScreenState extends State<MedicalConditionsScreen> {
  final Set<String> _selectedConditions = {};
  final TextEditingController _otherController = TextEditingController();

  final List<String> _medicalConditions = [
    'Diabetes',
    'Hypertension',
    'High Cholesterol',
    'Celiac Disease',
    'IBS/Digestive Issues',
    'Heart Disease',
  ];

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medical Information'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Medical Information',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'This helps us suggest recipes suited to your health needs',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            // Medical Conditions
            ..._medicalConditions.map((condition) {
              final value = condition.toLowerCase().replaceAll('/', '_').replaceAll(' ', '_');
              return CheckboxListTile(
                title: Text(condition),
                value: _selectedConditions.contains(value),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedConditions.add(value);
                    } else {
                      _selectedConditions.remove(value);
                    }
                  });
                },
                contentPadding: EdgeInsets.zero,
              );
            }),
            const SizedBox(height: 24),

            // Other Conditions
            Text(
              'Other Conditions (Optional)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _otherController,
              decoration: InputDecoration(
                hintText: 'Enter any other conditions',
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
                onPressed: () {
                  final conditions = _selectedConditions.toList();
                  if (_otherController.text.isNotEmpty) {
                    conditions.add(_otherController.text.toLowerCase());
                  }

                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ConfirmationScreen(
                        healthGoal: widget.healthGoal,
                        dietaryPreferences: widget.dietaryPreferences,
                        allergies: widget.allergies,
                        medicalConditions: conditions,
                        dailyCalorieTarget: widget.dailyCalorieTarget,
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
