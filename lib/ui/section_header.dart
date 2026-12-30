import 'package:material_ui/material_ui.dart';

import '../theme/spacing.dart';

/// Title of a group of content, with an optional [action] beside it.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Spacing.xl, bottom: Spacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            ?action,
          ],
        ),
      );
}
