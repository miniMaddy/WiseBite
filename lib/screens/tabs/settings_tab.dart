import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wisebite_app/providers/user_provider.dart';
import 'package:wisebite_app/screens/onboarding/welcome_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: Consumer<UserProvider>(
        builder: (context, userProvider, _) {
          final profile = userProvider.userProfile;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Section
                Text(
                  'Profile',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'Health Goal',
                  value: profile?.healthGoal.replaceAll('_', ' ').toUpperCase() ?? 'N/A',
                  onTap: () {
                    // TODO: Edit health goal
                  },
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'Dietary Preferences',
                  value: profile?.dietaryPreferences.join(', ').toUpperCase() ?? 'None',
                  onTap: () {
                    // TODO: Edit dietary preferences
                  },
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'Allergies',
                  value: profile?.allergies.join(', ') ?? 'None',
                  onTap: () {
                    // TODO: Edit allergies
                  },
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'Medical Conditions',
                  value: profile?.medicalConditions.join(', ').toUpperCase() ?? 'None',
                  onTap: () {
                    // TODO: Edit medical conditions
                  },
                ),
                const SizedBox(height: 24),

                // App Preferences
                Text(
                  'App Preferences',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Enable Notifications'),
                  subtitle: const Text('Receive meal suggestions and reminders'),
                  value: true,
                  onChanged: (value) {
                    // TODO: Toggle notifications
                  },
                ),
                const SizedBox(height: 24),

                // Privacy & Data
                Text(
                  'Privacy & Data',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'All data is stored locally on your device',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      _showClearDataDialog(context, userProvider);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    child: const Text('Clear All Data'),
                  ),
                ),
                const SizedBox(height: 24),

                // About
                Text(
                  'About',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'App Version',
                  value: '1.0.0',
                  onTap: null,
                ),
                const SizedBox(height: 12),
                _buildSettingCard(
                  context,
                  title: 'Privacy Policy',
                  value: 'Tap to view',
                  onTap: () {
                    // TODO: Open privacy policy
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingCard(
    BuildContext context, {
    required String title,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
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
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onTap != null) const Icon(Icons.chevron_right),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showClearDataDialog(BuildContext context, UserProvider userProvider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Clear All Data?'),
          content: const Text(
            'This will delete all your data including inventory, meal history, and preferences. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                await userProvider.clearUserData();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                    (route) => false,
                  );
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }
}
