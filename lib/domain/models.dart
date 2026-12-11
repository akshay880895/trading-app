import 'package:trading_app/core/money.dart';

enum OrderSide { buy, sell }

class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
  });

  final String symbol;
  final Money ltp;
  final Money previousClose;

  Money get change => ltp - previousClose;

  int get changePercentHundredths {
    if (previousClose.paise == 0) return 0;
    return roundedDiv(
      (ltp.paise - previousClose.paise) * 10000,
      previousClose.paise,
    );
  }

  StockQuote copyWith({Money? ltp}) {
    return StockQuote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      previousClose: previousClose,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StockQuote &&
        other.symbol == symbol &&
        other.ltp == ltp &&
        other.previousClose == previousClose;
  }

  @override
  int get hashCode => Object.hash(symbol, ltp, previousClose);
}

class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required List<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
    );
  }
}

class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalCostPaise,
  });

  final String symbol;
  final int quantity;
  final int totalCostPaise;

  Money get invested => Money(totalCostPaise);

  Money get averageCost {
    if (quantity <= 0) return Money.zero;
    return Money(roundedDiv(totalCostPaise, quantity));
  }
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int pricePaise;
  final DateTime executedAt;

  int get valuePaise => pricePaise * quantity;

  Money get price => Money(pricePaise);

  Money get value => Money(valuePaise);
}
