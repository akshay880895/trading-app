import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/market_feed.dart';

void main() {
  test('formats rupees with Indian grouping and exact paise', () {
    expect(formatMoney(Money.zero), '₹0.00');
    expect(formatMoney(const Money(100)), '₹1.00');
    expect(formatMoney(const Money(123456)), '₹1,234.56');
    expect(formatMoney(const Money(100000000)), '₹10,00,000.00');
    expect(formatMoney(const Money(-123456)), '-₹1,234.56');
    expect(formatMoney(const Money(250), signed: true), '+₹2.50');
    expect(formatMoney(Money.zero, signed: true), '₹0.00');
    expect(formatPercent(1234), '+12.34%');
    expect(formatPercent(-50), '-0.50%');
    expect(formatPercent(0), '0.00%');
  });

  test('rounds half away from zero', () {
    expect(roundedDiv(5, 2), 3);
    expect(roundedDiv(-5, 2), -3);
    expect(roundedDiv(40250, 4), 10063);
    expect(roundedDiv(10000, 2), 5000);
  });

  test('price step always moves and stays inside the session band', () {
    final random = Random(7);
    const anchor = Money(100000);
    var price = anchor;
    for (var i = 0; i < 500; i++) {
      final next = PriceStepper.step(
        ltp: price,
        anchor: anchor,
        random: random,
      );
      expect(next.paise, isNot(price.paise));
      expect(next.paise, inInclusiveRange(85000, 115000));
      price = next;
    }
  });

  test('tick interval matches the configured rate', () {
    expect(tickInterval(1, 10), const Duration(milliseconds: 100));
    expect(tickInterval(2, 10), const Duration(milliseconds: 50));
    expect(tickInterval(5, 10), const Duration(milliseconds: 20));
    expect(tickInterval(10, 10), const Duration(milliseconds: 10));
  });
}
