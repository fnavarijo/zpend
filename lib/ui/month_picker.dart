import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/month.dart';

/// Previous / label / next control for a month.
class MonthPicker extends StatelessWidget {
  const MonthPicker({super.key, required this.month, required this.onPrevious, required this.onNext});

  final YearMonth month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: onPrevious),
          Text(DateFormat.yMMMM().format(month.firstDay), style: Theme.of(context).textTheme.titleMedium),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: onNext),
        ],
      );
}
