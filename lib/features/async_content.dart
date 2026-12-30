import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/error_state.dart';

/// Shows [builder] once every one of [providers] has a value.
///
/// Until then it shows an [ErrorState] if any provider failed, otherwise a
/// loading indicator. Failure wins, so it stays visible while Riverpod retries.
class AsyncContent extends ConsumerWidget {
  const AsyncContent({super.key, required this.providers, required this.builder});

  final List<StreamProvider<Object?>> providers;

  /// Can safely call `requireValue` on every one of [providers].
  final Widget Function(BuildContext context, WidgetRef ref) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = [for (final p in providers) ref.watch(p)];
    if (values.any((v) => v.hasError)) {
      return ErrorState(
        onRetry: () {
          for (final p in providers) {
            if (ref.read(p).hasError) ref.invalidate(p);
          }
        },
      );
    }
    if (values.any((v) => !v.hasValue)) return const Center(child: CircularProgressIndicator());
    return builder(context, ref);
  }
}
