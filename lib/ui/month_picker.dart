import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/month.dart';
import '../theme/spacing.dart';

/// Previous / label / next control for a month.
class MonthPicker extends StatelessWidget {
  const MonthPicker({super.key, required this.month, required this.onPrevious, required this.onNext});

  final YearMonth month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: Spacing.sm,
        children: [
          IconButton(tooltip: 'Previous month', icon: const Icon(Icons.chevron_left), onPressed: onPrevious),
          Flexible(
            child: Text(
              DateFormat.yMMMM().format(month.firstDay),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(tooltip: 'Next month', icon: const Icon(Icons.chevron_right), onPressed: onNext),
        ],
      );
}
