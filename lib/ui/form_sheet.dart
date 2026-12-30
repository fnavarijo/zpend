import 'package:material_ui/material_ui.dart';

import '../theme/spacing.dart';

/// Opens a [FormSheet] in a bottom sheet that can grow to the full screen height.
Future<T?> showFormSheet<T>(BuildContext context, {required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(context: context, isScrollControlled: true, useSafeArea: true, builder: builder);

/// Layout of a form in a bottom sheet: a title, a scrollable body, and a
/// primary button that stays above the keyboard.
///
/// Validating and saving are up to the form.
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.child,
  });

  final String title;
  final String actionLabel;

  /// Null disables the button, for example while saving.
  final VoidCallback? onAction;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Spacing.md,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                Flexible(child: SingleChildScrollView(child: child)),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
          ),
        ),
      );
}
