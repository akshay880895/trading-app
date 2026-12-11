import 'package:trading_app/core/money.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';

class ParsedQuantity {
  const ParsedQuantity._({this.quantity, this.message});

  final int? quantity;
  final String? message;

  static const empty = ParsedQuantity._(message: 'Enter a quantity.');
}

class QuantityParser {
  static ParsedQuantity parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return ParsedQuantity.empty;
    if (text.startsWith('-')) {
      return const ParsedQuantity._(
        message: 'Quantity must be greater than 0.',
      );
    }
    if (text.contains('.') || text.contains(',')) {
      return const ParsedQuantity._(
        message: 'Quantity must be a whole number.',
      );
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
      return const ParsedQuantity._(message: 'Enter a valid whole number.');
    }
    final value = int.tryParse(text);
    if (value == null) {
      return const ParsedQuantity._(message: 'Enter a valid whole number.');
    }
    if (value == 0) {
      return const ParsedQuantity._(
        message: 'Quantity must be greater than 0.',
      );
    }
    if (value > maxOrderQuantity) {
      return const ParsedQuantity._(
        message: 'Quantity cannot exceed 10,00,000.',
      );
    }
    return ParsedQuantity._(quantity: value);
  }
}

sealed class TradeResult {
  const TradeResult();
}

class TradeSuccess extends TradeResult {
  const TradeSuccess({
    required this.order,
    required this.balancePaise,
    required this.holding,
  });

  final OrderRecord order;
  final int balancePaise;
  final Holding? holding;
}

class TradeFailure extends TradeResult {
  const TradeFailure(this.message);

  final String message;
}

class OrderExecutor {
  static String? rejection({
    required int balancePaise,
    required Holding? holding,
    required StockQuote quote,
    required OrderSide side,
    required int quantity,
  }) {
    if (quantity <= 0) return 'Quantity must be greater than 0.';
    if (quantity > maxOrderQuantity) return 'Quantity cannot exceed 10,00,000.';
    if (quote.ltp.paise <= 0) return 'Live price is unavailable.';
    if (side == OrderSide.buy) {
      final cost = quote.ltp.paise * quantity;
      if (cost > balancePaise) {
        return 'Insufficient balance. This order needs ${formatMoney(Money(cost))} '
            'but you have ${formatMoney(Money(balancePaise))}.';
      }
      return null;
    }
    if (holding == null ||
        holding.quantity <= 0 ||
        holding.symbol != quote.symbol) {
      return 'You do not hold ${quote.symbol}.';
    }
    if (quantity > holding.quantity) {
      return 'Only ${holding.quantity} shares of ${quote.symbol} available to sell.';
    }
    return null;
  }

  static TradeResult execute({
    required int balancePaise,
    required Holding? holding,
    required StockQuote quote,
    required OrderSide side,
    required int quantity,
    required DateTime executedAt,
    required String orderId,
  }) {
    final message = rejection(
      balancePaise: balancePaise,
      holding: holding,
      quote: quote,
      side: side,
      quantity: quantity,
    );
    if (message != null) return TradeFailure(message);

    final fill = quote.ltp.paise;
    final notion = fill * quantity;
    final Holding? nextHolding;
    final int nextBalance;
    if (side == OrderSide.buy) {
      nextBalance = balancePaise - notion;
      nextHolding = Holding(
        symbol: quote.symbol,
        quantity: (holding?.quantity ?? 0) + quantity,
        totalCostPaise: (holding?.totalCostPaise ?? 0) + notion,
      );
    } else {
      nextBalance = balancePaise + notion;
      final remaining = holding!.quantity - quantity;
      if (remaining == 0) {
        nextHolding = null;
      } else {
        final removedCost = roundedDiv(
          holding.totalCostPaise * quantity,
          holding.quantity,
        ).clamp(0, holding.totalCostPaise).toInt();
        nextHolding = Holding(
          symbol: holding.symbol,
          quantity: remaining,
          totalCostPaise: holding.totalCostPaise - removedCost,
        );
      }
    }

    return TradeSuccess(
      balancePaise: nextBalance,
      holding: nextHolding,
      order: OrderRecord(
        id: orderId,
        symbol: quote.symbol,
        side: side,
        quantity: quantity,
        pricePaise: fill,
        executedAt: executedAt,
      ),
    );
  }
}

class PositionMath {
  static int currentValuePaise(Holding holding, Money ltp) =>
      ltp.paise * holding.quantity;

  static int pnlPaise(Holding holding, Money ltp) {
    return currentValuePaise(holding, ltp) - holding.totalCostPaise;
  }

  static int pnlPercentHundredths(Holding holding, Money ltp) {
    if (holding.totalCostPaise == 0) return 0;
    return roundedDiv(pnlPaise(holding, ltp) * 10000, holding.totalCostPaise);
  }

  static ({int invested, int current, int pnl, int percent}) rollup(
    Iterable<Holding> holdings,
    Money Function(String symbol) ltpOf,
  ) {
    var invested = 0;
    var current = 0;
    for (final holding in holdings) {
      invested += holding.totalCostPaise;
      current += currentValuePaise(holding, ltpOf(holding.symbol));
    }
    final pnl = current - invested;
    final percent = invested == 0 ? 0 : roundedDiv(pnl * 10000, invested);
    return (invested: invested, current: current, pnl: pnl, percent: percent);
  }
}

enum HoldingSort { pnl, symbol, value }

List<Holding> sortHoldings(
  List<Holding> holdings,
  Money Function(String symbol) ltpOf,
  HoldingSort sort,
) {
  final copy = [...holdings];
  copy.sort((a, b) {
    final primary = switch (sort) {
      HoldingSort.pnl => PositionMath.pnlPaise(
        b,
        ltpOf(b.symbol),
      ).compareTo(PositionMath.pnlPaise(a, ltpOf(a.symbol))),
      HoldingSort.symbol => a.symbol.compareTo(b.symbol),
      HoldingSort.value => PositionMath.currentValuePaise(
        b,
        ltpOf(b.symbol),
      ).compareTo(PositionMath.currentValuePaise(a, ltpOf(a.symbol))),
    };
    if (primary != 0) return primary;
    return a.symbol.compareTo(b.symbol);
  });
  return copy;
}
