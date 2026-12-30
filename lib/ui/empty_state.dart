import 'package:material_ui/material_ui.dart';

import '../theme/spacing.dart';

/// Says what to do when there is nothing to show, and offers the [action].
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.action});

  final String message;
  final ({String label, VoidCallback onPressed})? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.sm,
      children: [
        Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        if (action case (:final label, :final onPressed))
          FilledButton.tonal(onPressed: onPressed, child: Text(label)),
      ],
    );
  }
}
