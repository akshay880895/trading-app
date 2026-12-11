import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/trading.dart';

void main() {
  test('parser rejects empty, zero, negative, and fractional quantities', () {
    expect(QuantityParser.parse('').message, 'Enter a quantity.');
    expect(
      QuantityParser.parse('0').message,
      'Quantity must be greater than 0.',
    );
    expect(
      QuantityParser.parse('-3').message,
      'Quantity must be greater than 0.',
    );
    expect(
      QuantityParser.parse('1.5').message,
      'Quantity must be a whole number.',
    );
    expect(
      QuantityParser.parse('1,000').message,
      'Quantity must be a whole number.',
    );
    expect(
      QuantityParser.parse('1000001').message,
      'Quantity cannot exceed 10,00,000.',
    );
    expect(QuantityParser.parse(' 010 ').quantity, 10);
    expect(QuantityParser.parse('25').quantity, 25);
  });

  test(
    'buy debits the exact fill and updates average cost from total cost',
    () {
      final deps = AppDependencies.inMemory();
      addTearDown(deps.feed.dispose);
      deps.feed.debugSetLtp('RELIANCE', const Money(10050));

      final first = deps.portfolio.placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 3,
      );
      expect(first, isA<TradeSuccess>());
      expect(deps.portfolio.balance.paise, initialBalancePaise - 30150);
      expect(deps.portfolio.holdingFor('RELIANCE')!.totalCostPaise, 30150);
      expect(deps.portfolio.holdingFor('RELIANCE')!.averageCost.paise, 10050);

      deps.feed.debugSetLtp('RELIANCE', const Money(10100));
      deps.portfolio.placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 1,
      );
      final holding = deps.portfolio.holdingFor('RELIANCE')!;
      expect(holding.quantity, 4);
      expect(holding.totalCostPaise, 40250);
      expect(holding.averageCost.paise, 10063);
      expect(deps.portfolio.balance.paise, initialBalancePaise - 40250);
      expect(deps.portfolio.orders.first.pricePaise, 10100);
      expect(deps.portfolio.orders.first.valuePaise, 10100);
    },
  );

  test(
    'sell credits the fill, blocks overselling, and removes a flat position',
    () {
      final deps = AppDependencies.inMemory();
      addTearDown(deps.feed.dispose);
      deps.feed.debugSetLtp('TCS', const Money(10000));
      deps.portfolio.placeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 4,
      );

      final tooMany = deps.portfolio.placeOrder(
        symbol: 'TCS',
        side: OrderSide.sell,
        quantity: 5,
      );
      expect(tooMany, isA<TradeFailure>());
      expect((tooMany as TradeFailure).message, contains('Only 4 shares'));
      expect(deps.portfolio.holdingFor('TCS')!.quantity, 4);
      expect(deps.portfolio.balance.paise, initialBalancePaise - 40000);

      deps.feed.debugSetLtp('TCS', const Money(10100));
      final partial = deps.portfolio.placeOrder(
        symbol: 'TCS',
        side: OrderSide.sell,
        quantity: 1,
      );
      expect(partial, isA<TradeSuccess>());
      expect(deps.portfolio.balance.paise, initialBalancePaise - 40000 + 10100);
      expect(deps.portfolio.holdingFor('TCS')!.quantity, 3);

      deps.feed.debugSetLtp('INFY', const Money(5000));
      deps.portfolio.placeOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 2,
      );
      final balance = deps.portfolio.balance.paise;
      deps.portfolio.placeOrder(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 2,
      );
      expect(deps.portfolio.holdingFor('INFY'), isNull);
      expect(deps.portfolio.balance.paise, balance + 10000);
    },
  );

  test('buy above balance and unknown symbols do not change the book', () {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    final rejected = deps.portfolio.placeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 100000,
    );
    expect(rejected, isA<TradeFailure>());
    expect(
      (rejected as TradeFailure).message,
      contains('Insufficient balance'),
    );
    expect(deps.portfolio.balance.paise, initialBalancePaise);
    expect(deps.portfolio.holdings, isEmpty);
    expect(deps.portfolio.orders, isEmpty);

    final missing = deps.portfolio.placeOrder(
      symbol: 'NOPE',
      side: OrderSide.buy,
      quantity: 1,
    );
    expect((missing as TradeFailure).message, 'Unknown stock.');

    final naked = deps.portfolio.placeOrder(
      symbol: 'ITC',
      side: OrderSide.sell,
      quantity: 1,
    );
    expect((naked as TradeFailure).message, 'You do not hold ITC.');
  });

  test('rollup equals the sum of row P&L and sort follows live prices', () {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    deps.feed.debugSetLtp('RELIANCE', const Money(200000));
    deps.feed.debugSetLtp('TCS', const Money(100000));
    deps.portfolio.placeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 1,
    );
    deps.portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);

    Money ltpOf(String symbol) => deps.feed.current(symbol).ltp;
    final holdings = deps.portfolio.holdings;
    final totals = PositionMath.rollup(holdings, ltpOf);
    var invested = 0;
    var current = 0;
    var pnl = 0;
    for (final holding in holdings) {
      invested += holding.totalCostPaise;
      current += PositionMath.currentValuePaise(holding, ltpOf(holding.symbol));
      pnl += PositionMath.pnlPaise(holding, ltpOf(holding.symbol));
    }
    expect(totals.invested, invested);
    expect(totals.current, current);
    expect(totals.pnl, pnl);

    final byPnl = sortHoldings(
      holdings,
      ltpOf,
      HoldingSort.pnl,
    ).map((h) => h.symbol).toList();
    expect(byPnl.first, 'RELIANCE');

    deps.feed.debugSetLtp('RELIANCE', const Money(1000));
    deps.feed.debugSetLtp('TCS', const Money(900000));
    final flipped = sortHoldings(
      deps.portfolio.holdings,
      ltpOf,
      HoldingSort.pnl,
    ).map((h) => h.symbol).toList();
    expect(flipped, ['TCS', 'RELIANCE']);
    expect(
      sortHoldings(
        deps.portfolio.holdings,
        ltpOf,
        HoldingSort.symbol,
      ).map((h) => h.symbol),
      ['RELIANCE', 'TCS'],
    );
  });
}
