import 'package:material_ui/material_ui.dart';

import '../core/currency.dart';
import '../core/money.dart';
import '../theme/text_styles.dart';

/// A formatted amount. Negative amounts use the error colour, and a long
/// amount shrinks to fit instead of wrapping or being cut off.
class AmountText extends StatelessWidget {
  const AmountText(this.cents, {super.key, this.currency = Currency.gtq, this.style});

  final int cents;
  final Currency currency;

  /// Defaults to the surrounding text style.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          Money.format(cents, currency),
          maxLines: 1,
          style: (style ?? DefaultTextStyle.of(context).style)
              .copyWith(color: cents < 0 ? Theme.of(context).colorScheme.error : null)
              .tabular,
        ),
      );
}
