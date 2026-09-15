import '../core/money.dart';
import 'models/models.dart';

const alertThresholds = [75, 100];

/// An alert that should be raised and recorded.
class PendingAlert {
  const PendingAlert({
    required this.scope,
    required this.scopeId,
    required this.periodKey,
    required this.threshold,
    required this.consumed,
    required this.limit,
  });

  final AlertScope scope;
  final int scopeId;
  final String periodKey;
  final int threshold;
  final int consumed;
  final int limit;

  int get percent => (Money.ratio(consumed, limit) * 100).floor();
}

/// Returns the thresholds crossed by [consumed]/[limit] that have not yet
/// fired for the same scope/id/period, in ascending order. A zero or
/// negative limit never fires.
List<PendingAlert> evaluateThresholds({
  required AlertScope scope,
  required int scopeId,
  required String periodKey,
  required int consumed,
  required int limit,
  required Iterable<AlertEvent> alreadyFired,
}) {
  if (limit <= 0) return const [];
  final ratio = Money.ratio(consumed, limit);
  final fired = alreadyFired
      .where((e) => e.scope == scope && e.scopeId == scopeId && e.periodKey == periodKey)
      .map((e) => e.threshold)
      .toSet();
  return [
    for (final t in alertThresholds)
      if (ratio >= t / 100 && !fired.contains(t))
        PendingAlert(
          scope: scope,
          scopeId: scopeId,
          periodKey: periodKey,
          threshold: t,
          consumed: consumed,
          limit: limit,
        ),
  ];
}
