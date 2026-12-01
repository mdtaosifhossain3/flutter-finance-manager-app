import 'package:flutter_test/flutter_test.dart';
import '../playground/money_convert.dart';

void main() {
  group('Money Value Object Tests', () {
    test(
      'equal amount and currency produce equal Money instances and same hashCode',
      () {
        final m1 = Money(amount: 500, currency: 'bdt');
        final m2 = Money(amount: 500.0, currency: 'BDT');

        expect(m1, equals(m2));
        expect(m1.hashCode, equals(m2.hashCode));
        expect(m1.currency.value, 'BDT');
      },
    );

    test('different amount or different currency are not equal', () {
      final bdt500 = Money(amount: 500, currency: 'BDT');
      final bdt300 = Money(amount: 300, currency: 'BDT');
      final usd500 = Money(amount: 500, currency: 'USD');

      expect(bdt500 == bdt300, isFalse);
      expect(bdt500 == usd500, isFalse);
    });

    test('add and subtract are immutable and return new Money instances', () {
      final initial = Money(amount: 1000, currency: 'BDT');
      final expense = Money(amount: 250, currency: 'BDT');

      final remaining = initial.subtract(expense);
      final totalAfterAdd = remaining.add(Money(amount: 100, currency: 'BDT'));

      // আগের অবজেক্ট অপরিবর্তিত আছে
      expect(initial.amount, 1000.0);
      expect(expense.amount, 250.0);

      // নতুন অবজেক্টগুলোতে সঠিক মান এসেছে
      expect(remaining.amount, 750.0);
      expect(totalAfterAdd.amount, 850.0);
      expect(totalAfterAdd.toString(), 'BDT 850.00');
    });

    test('throws ArgumentError on negative amount or mismatched currency', () {
      expect(() => Money(amount: -50, currency: 'BDT'), throwsArgumentError);

      final bdt = Money(amount: 200, currency: 'BDT');
      final usd = Money(amount: 10, currency: 'USD');

      expect(() => bdt.add(usd), throwsArgumentError);
    });

    test(
      'throws StateError when subtracting more than balance if negative not allowed',
      () {
        final balance = Money(amount: 100, currency: 'BDT');
        final withdraw = Money(amount: 150, currency: 'BDT');

        expect(() => balance.subtract(withdraw), throwsStateError);
      },
    );

    test('asRecord returns named record with amount and currency', () {
      final money = Money(amount: 75.5, currency: 'USD');
      final rec = money.asRecord;

      expect(rec.amount, 75.5);
      expect(rec.currency, 'USD');
    });
  });
}
