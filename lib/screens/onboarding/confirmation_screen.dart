import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/screens/home_screen.dart';

class ConfirmationScreen extends StatefulWidget {
  final String healthGoal;
  final List<String> dietaryPreferences;
  final List<String> allergies;
  final List<String> medicalConditions;
  final int? dailyCalorieTarget;

  const ConfirmationScreen({
    Key? key,
    required this.healthGoal,
    required this.dietaryPreferences,
    required this.allergies,
    required this.medicalConditions,
    this.dailyCalorieTarget,
  }) : super(key: key);

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmation'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review Your Profile',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),

            // Health Goal
            _buildSummaryCard(
              context,
              title: 'Health Goal',
              value: widget.healthGoal.replaceAll('_', ' ').toUpperCase(),
            ),
            const SizedBox(height: 16),

            // Dietary Preferences
            if (widget.dietaryPreferences.isNotEmpty)
              _buildSummaryCard(
                context,
                title: 'Dietary Preferences',
                value: widget.dietaryPreferences
                    .map((e) => e.replaceAll('_', ' ').toUpperCase())
                    .join(', '),
              ),
            if (widget.dietaryPreferences.isNotEmpty) const SizedBox(height: 16),

            // Allergies
            if (widget.allergies.isNotEmpty)
              _buildSummaryCard(
                context,
                title: 'Allergies',
                value: widget.allergies.join(', '),
              ),
            if (widget.allergies.isNotEmpty) const SizedBox(height: 16),

            // Medical Conditions
            if (widget.medicalConditions.isNotEmpty)
              _buildSummaryCard(
                context,
                title: 'Medical Conditions',
                value: widget.medicalConditions
                    .map((e) => e.replaceAll('_', ' ').toUpperCase())
                    .join(', '),
              ),
            if (widget.medicalConditions.isNotEmpty) const SizedBox(height: 16),

            // Daily Calorie Target
            if (widget.dailyCalorieTarget != null)
              _buildSummaryCard(
                context,
                title: 'Daily Calorie Target',
                value: '${widget.dailyCalorieTarget} kcal',
              ),
            if (widget.dailyCalorieTarget != null) const SizedBox(height: 16),

            const SizedBox(height: 40),

            // Edit Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _isLoading ? null : () => Navigator.pop(context),
                child: const Text('Edit'),
              ),
            ),
            const SizedBox(height: 12),

            // Start Using WiseBite Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                onPressed: _isLoading ? null : _saveProfile,
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Start Using WiseBite'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    try {
      final userProvider = context.read<UserProvider>();
      await userProvider.saveUserProfile(
        healthGoal: widget.healthGoal,
        dietaryPreferences: widget.dietaryPreferences,
        allergies: widget.allergies,
        medicalConditions: widget.medicalConditions,
        dailyCalorieTarget: widget.dailyCalorieTarget,
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
