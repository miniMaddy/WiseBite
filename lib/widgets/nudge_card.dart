import 'package:flutter/material.dart';
import 'package:wisebite_app/models/nudge.dart';

class NudgeCard extends StatelessWidget {
  final Nudge nudge;
  final VoidCallback? onDismiss;
  final VoidCallback? onAction;

  const NudgeCard({
    Key? key,
    required this.nudge,
    this.onDismiss,
    this.onAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getBackgroundColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getBorderColor(context),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon and close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _getIconForType(nudge.type),
                    color: _getIconColor(context),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _getTitleForType(nudge.type),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              if (onDismiss != null)
                GestureDetector(
                  onTap: onDismiss,
                  child: Icon(
                    Icons.close,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Nudge text
          Text(
            nudge.text,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Action button if applicable
          if (onAction != null)
            SizedBox(
              width: double.infinity,
              height: 40,
              child: FilledButton.tonal(
                onPressed: onAction,
                child: Text(_getActionButtonText(nudge.type)),
              ),
            ),
        ],
      ),
    );
  }

  Color _getBackgroundColor(BuildContext context) {
    switch (nudge.type) {
      case 'financial_motivation':
        return Colors.green.withOpacity(0.1);
      case 'recipe_suggestion':
        return Colors.blue.withOpacity(0.1);
      case 'health_tip':
        return Colors.orange.withOpacity(0.1);
      case 'habit_reminder':
        return Colors.purple.withOpacity(0.1);
      default:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }

  Color _getBorderColor(BuildContext context) {
    switch (nudge.type) {
      case 'financial_motivation':
        return Colors.green.withOpacity(0.3);
      case 'recipe_suggestion':
        return Colors.blue.withOpacity(0.3);
      case 'health_tip':
        return Colors.orange.withOpacity(0.3);
      case 'habit_reminder':
        return Colors.purple.withOpacity(0.3);
      default:
        return Theme.of(context).colorScheme.outline;
    }
  }

  Color _getIconColor(BuildContext context) {
    switch (nudge.type) {
      case 'financial_motivation':
        return Colors.green;
      case 'recipe_suggestion':
        return Colors.blue;
      case 'health_tip':
        return Colors.orange;
      case 'habit_reminder':
        return Colors.purple;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'financial_motivation':
        return Icons.savings;
      case 'recipe_suggestion':
        return Icons.restaurant;
      case 'health_tip':
        return Icons.favorite;
      case 'habit_reminder':
        return Icons.notifications;
      default:
        return Icons.info;
    }
  }

  String _getTitleForType(String type) {
    switch (type) {
      case 'financial_motivation':
        return 'Money Tip';
      case 'recipe_suggestion':
        return 'Recipe Idea';
      case 'health_tip':
        return 'Health Tip';
      case 'habit_reminder':
        return 'Reminder';
      default:
        return 'Notification';
    }
  }

  String _getActionButtonText(String type) {
    switch (type) {
      case 'recipe_suggestion':
        return 'View Recipes';
      case 'financial_motivation':
        return 'Cook at Home';
      case 'habit_reminder':
        return 'Log Meal';
      default:
        return 'Learn More';
    }
  }
}
