import 'package:material_ui/material_ui.dart';

import '../theme/spacing.dart';

/// Opens a [FormSheet] in a bottom sheet that can grow to the full screen height.
Future<T?> showFormSheet<T>(BuildContext context, {required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: builder,
    );

/// Validates [form] and returns whether it is valid. If it isn't, scrolls to
/// the topmost invalid field, whose message may be out of view.
bool validateAndReveal(FormState form) {
  final invalid = form.validateGranularly();
  if (invalid.isEmpty) return true;
  double top(FormFieldState<Object?> field) =>
      (field.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
  // Fields come in the order they were first shown, not their order on screen.
  final topmost = invalid.reduce((a, b) => top(a) <= top(b) ? a : b);
  // Slightly below the top edge, so the field's floating label shows too.
  Scrollable.ensureVisible(topmost.context, alignment: 0.2);
  return false;
}

/// Layout of a form in a bottom sheet: a title, scrollable fields, and a
/// primary button that stays above the keyboard.
///
/// Validating and saving are up to the form.
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.children,
  });

  final String title;
  final String actionLabel;

  /// Null disables the button, for example while saving.
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Padding(
            // The drag handle already leaves space above the title.
            padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                Flexible(
                  child: SingleChildScrollView(
                    // Inside the scroll view, so an outlined first field's floating label isn't clipped.
                    padding: const EdgeInsets.only(top: Spacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Spacing.lg,
                      children: children,
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.md),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
          ),
        ),
      );
}
