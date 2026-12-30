import 'package:material_ui/material_ui.dart';

import '../core/currency.dart';
import '../core/money.dart';
import '../theme/text_styles.dart';

/// Text field that edits an amount in cents.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.label = 'Amount',
    this.autofocus = false,
    this.currency = Currency.gtq,
    this.prominent = false,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final Currency currency;

  /// Shows the amount as the dominant number of the form.
  final bool prominent;

  static String initialText(int? cents) => cents == null || cents == 0 ? '' : (cents / 100).toStringAsFixed(2);

  static const _hint = '0.00';

  String get _prefix => '${currency.symbol} ';

  @override
  Widget build(BuildContext context) {
    if (!prominent) return _field(InputDecoration(labelText: label, prefixText: _prefix));
    return LayoutBuilder(
      builder: (context, constraints) => ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, value, _) {
          final style = _styleThatFits(context, value.text.isEmpty ? _hint : value.text, constraints.maxWidth);
          final colors = Theme.of(context).colorScheme;
          return _field(
            InputDecoration(
              labelText: label,
              // Always floating, so the currency shows before anything is typed.
              floatingLabelBehavior: FloatingLabelBehavior.always,
              prefixText: _prefix,
              prefixStyle: style.copyWith(color: colors.onSurfaceVariant),
              hintText: _hint,
              hintStyle: style.copyWith(color: colors.outline),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            style: style,
          );
        },
      ),
    );
  }

  Widget _field(InputDecoration decoration, {TextStyle? style}) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        style: style,
        decoration: decoration,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (v) {
          final cents = Money.parse(v ?? '');
          if (cents == null || cents <= 0) return 'Enter an amount greater than 0';
          return null;
        },
      );

  /// The dominant number style, made smaller until prefix and [text] fit in
  /// [maxWidth]. Extremely long input scrolls instead of becoming unreadable.
  TextStyle _styleThatFits(BuildContext context, String text, double maxWidth) {
    const step = 2.0;
    const cursorSpace = 4.0;
    final textTheme = Theme.of(context).textTheme;
    final smallest = textTheme.titleLarge!.fontSize!;
    var style = textTheme.displayMedium!.tabular;
    // Large text doesn't always scale evenly, so measure each size.
    while (style.fontSize! > smallest && _width(context, '$_prefix$text', style) > maxWidth - cursorSpace) {
      style = style.copyWith(fontSize: style.fontSize! - step);
    }
    return style;
  }

  static double _width(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      // Text widgets apply the bold text setting themselves; a painter doesn't.
      text: TextSpan(
        text: text,
        style: MediaQuery.boldTextOf(context) ? style.copyWith(fontWeight: FontWeight.bold) : style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}
