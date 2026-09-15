import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/domain/alert_engine.dart';
import 'package:zpend/domain/models/models.dart';

void main() {
  final now = DateTime(2026, 9, 15);
  AlertEvent fired(int threshold) => AlertEvent(
      id: 1, scope: AlertScope.card, scopeId: 7, periodKey: '2026-09-16', threshold: threshold, firedAt: now);

  List<PendingAlert> eval({required int consumed, required int limit, List<AlertEvent> already = const []}) =>
      evaluateThresholds(
        scope: AlertScope.card,
        scopeId: 7,
        periodKey: '2026-09-16',
        consumed: consumed,
        limit: limit,
        alreadyFired: already,
      );

  test('below 75 fires nothing', () => expect(eval(consumed: 74, limit: 100), isEmpty));
  test('exactly 75 fires 75', () {
    expect(eval(consumed: 75, limit: 100).map((a) => a.threshold), [75]);
  });
  test('jump past both fires both in order', () {
    expect(eval(consumed: 120, limit: 100).map((a) => a.threshold), [75, 100]);
  });
  test('already fired 75 only fires 100', () {
    expect(eval(consumed: 100, limit: 100, already: [fired(75)]).map((a) => a.threshold), [100]);
  });
  test('all fired fires nothing', () {
    expect(eval(consumed: 500, limit: 100, already: [fired(75), fired(100)]), isEmpty);
  });
  test('zero limit never fires', () => expect(eval(consumed: 500, limit: 0), isEmpty));
  test('different period does not count as fired', () {
    final other = AlertEvent(
        id: 2, scope: AlertScope.card, scopeId: 7, periodKey: '2026-08-16', threshold: 75, firedAt: now);
    expect(eval(consumed: 80, limit: 100, already: [other]).map((a) => a.threshold), [75]);
  });
  test('pending alert carries percent', () {
    expect(eval(consumed: 80, limit: 100).single.percent, 80);
  });
}
