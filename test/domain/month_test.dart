import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/month.dart';
import 'package:zpend/core/money.dart';

void main() {
  group('YearMonth', () {
    test('key pads month', () => expect(const YearMonth(2026, 9).key, '2026-09'));
    test('parse round-trips', () => expect(YearMonth.parse('2026-09'), const YearMonth(2026, 9)));
    test('next wraps year', () => expect(const YearMonth(2026, 12).next, const YearMonth(2027, 1)));
    test('previous wraps year', () => expect(const YearMonth(2026, 1).previous, const YearMonth(2025, 12)));
    test('lastDay handles Feb', () => expect(const YearMonth(2024, 2).lastDay.day, 29));
    test('contains', () {
      const m = YearMonth(2026, 9);
      expect(m.contains(DateTime(2026, 9, 30, 23, 59)), isTrue);
      expect(m.contains(DateTime(2026, 10, 1)), isFalse);
    });
  });

  group('Money', () {
    test('parse plain', () => expect(Money.parse('12.50'), 1250));
    test('parse with symbol and thousands', () => expect(Money.parse(r'$1,234.5'), 123450));
    test('parse garbage', () => expect(Money.parse('abc'), isNull));
    test('ratio zero limit', () => expect(Money.ratio(500, 0), 0));
    test('ratio', () => expect(Money.ratio(75, 100), 0.75));
  });
}
