import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/domain/statement_period.dart';

void main() {
  group('statementPeriodFor cutoff 15', () {
    test('on the cutoff day belongs to the closing statement', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 1, 15));
      expect(p.start, DateTime(2025, 12, 16));
      expect(p.end, DateTime(2026, 1, 15));
    });
    test('day after cutoff opens the next statement', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 1, 16));
      expect(p.start, DateTime(2026, 1, 16));
      expect(p.end, DateTime(2026, 2, 15));
    });
    test('end of year', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2025, 12, 31, 20));
      expect(p.start, DateTime(2025, 12, 16));
      expect(p.end, DateTime(2026, 1, 15));
    });
    test('contains is inclusive on both ends and ignores time', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 1, 20));
      expect(p.contains(DateTime(2026, 1, 16, 0, 1)), isTrue);
      expect(p.contains(DateTime(2026, 2, 15, 23, 59)), isTrue);
      expect(p.contains(DateTime(2026, 2, 16)), isFalse);
      expect(p.contains(DateTime(2026, 1, 15, 23, 59)), isFalse);
    });
    test('key is the start date', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 1, 20));
      expect(p.key, '2026-01-16');
    });
    test('next and previous', () {
      final p = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 1, 20));
      expect(p.next.start, DateTime(2026, 2, 16));
      expect(p.previous.end, DateTime(2026, 1, 15));
    });
  });
  test('cutoff 28 in February', () {
    final p = statementPeriodFor(cutoffDay: 28, date: DateTime(2026, 3, 1));
    expect(p.start, DateTime(2026, 3, 1));
    expect(p.end, DateTime(2026, 3, 28));
  });
}
