/// Persisted by index: append new values, never reorder.
enum AlertScope { category, card, month, cardUsd }

/// Record that an alert fired, used to avoid firing it twice.
class AlertEvent {
  const AlertEvent({
    required this.id,
    required this.scope,
    required this.scopeId,
    required this.periodKey,
    required this.threshold,
    required this.firedAt,
  });

  final int id;
  final AlertScope scope;

  /// Category id, card id (card, cardUsd), or 0 for the month scope.
  final int scopeId;

  /// `YYYY-MM` for category/month; statement start `YYYY-MM-DD` for card/cardUsd.
  final String periodKey;

  /// 75 or 100.
  final int threshold;
  final DateTime firedAt;
}
