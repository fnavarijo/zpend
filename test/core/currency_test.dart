import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/core/money.dart';

void main() {
  group('Money.format', () {
    test('defaults to quetzales', () => expect(Money.format(123456), 'Q 1,234.56'));
    test('dollars', () => expect(Money.format(10000, Currency.usd), r'$100.00'));
    test('zero and small amounts', () {
      expect(Money.format(0), 'Q 0.00');
      expect(Money.format(5, Currency.usd), r'$0.05');
    });
    test('negative amounts put the sign first', () {
      expect(Money.format(-1250), '-Q 12.50');
      expect(Money.format(-1250, Currency.usd), r'-$12.50');
    });
  });

  group('Currency', () {
    test('codes and symbols', () {
      expect(Currency.gtq.code, 'GTQ');
      expect(Currency.usd.code, 'USD');
      expect(Currency.gtq.symbol, 'Q');
      expect(Currency.usd.symbol, r'$');
    });

    test('fromCode round-trips', () {
      for (final c in Currency.values) {
        expect(Currency.fromCode(c.code), c);
      }
    });

    test('fromCode rejects unknown codes', () => expect(() => Currency.fromCode('EUR'), throwsArgumentError));
  });

  group('toBase', () {
    test('converts at the rate', () => expect(toBase(10000, 7850000), 78500));
    test('identity rate keeps the amount', () => expect(toBase(12345, rateScale), 12345));
    test('rounds half up', () {
      // 1 cent × 7.85 = 7.85 cents → 8
      expect(toBase(1, 7850000), 8);
      // 1 cent × 7.5 = 7.5 cents → 8
      expect(toBase(1, 7500000), 8);
      // 1 cent × 7.4999 = 7.4999 cents → 7
      expect(toBase(1, 7499900), 7);
    });
    test('large amounts do not overflow', () {
      // $10,000,000.00 at 7.8512
      expect(toBase(1000000000, 7851200), 7851200000);
    });
  });

  group('parseRate', () {
    test('parses decimals up to 4 places', () {
      expect(parseRate('7.85'), 7850000);
      expect(parseRate('7.8512'), 7851200);
      expect(parseRate('8'), 8000000);
      expect(parseRate(' 7.7 '), 7700000);
    });

    test('rejects invalid input', () {
      for (final input in ['', ' ', '0', '0.0000', '-7.85', 'abc', '7.12345', '7,85', '.5', '7.']) {
        expect(parseRate(input), isNull, reason: 'input "$input"');
      }
    });
  });

  group('formatRate', () {
    test('shows 2 to 4 decimals', () {
      expect(formatRate(7850000), '7.85');
      expect(formatRate(7851200), '7.8512');
      expect(formatRate(8000000), '8.00');
      expect(formatRate(7850500), '7.8505');
    });

    test('round-trips with parseRate', () {
      for (final s in ['7.85', '7.8512', '8.00', '10.1234']) {
        expect(formatRate(parseRate(s)!), s);
      }
    });
  });
}
