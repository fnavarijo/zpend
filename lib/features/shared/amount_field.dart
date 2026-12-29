import 'package:material_ui/material_ui.dart';

import '../../core/currency.dart';
import '../../core/money.dart';

/// Text field that edits an amount in cents.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.label = 'Amount',
    this.autofocus = false,
    this.currency = Currency.gtq,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final Currency currency;

  static String initialText(int? cents) => cents == null || cents == 0 ? '' : (cents / 100).toStringAsFixed(2);

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        decoration: InputDecoration(labelText: label, prefixText: '${currency.symbol} '),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (v) {
          final cents = Money.parse(v ?? '');
          if (cents == null || cents <= 0) return 'Enter an amount greater than 0';
          return null;
        },
      );
}
