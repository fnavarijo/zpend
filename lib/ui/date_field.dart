import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/spacing.dart';

/// Shows a date and opens the date picker to change it.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.date, required this.onChanged});

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: () => _pick(context),
          child: InputDecorator(
            decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.event)),
            child: Text(DateFormat.yMMMd().format(date), style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      );
}
