import 'package:flutter/foundation.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/trading.dart';

abstract class MarketRepository implements Listenable {
  List<String> get symbols;

  int get tickRate;

  void setTickRate(int ticksPerSecondPerStock);

  StockQuote current(String symbol);

  ValueListenable<StockQuote> watch(String symbol);
}

abstract class WatchlistRepository implements Listenable {
  List<Watchlist> get watchlists;

  Watchlist? get active;

  void select(String id);

  String? validateName(String raw, {String? ignoreId});

  String? create(String name);

  String? rename(String id, String name);

  void delete(String id);

  String? addSymbol(String id, String symbol);

  void removeSymbol(String id, String symbol);

  String? insertSymbol(String id, String symbol, int index);

  void reorder(String id, int oldIndex, int newIndex);
}

abstract class PortfolioRepository implements Listenable {
  Money get balance;

  List<Holding> get holdings;

  List<OrderRecord> get orders;

  Holding? holdingFor(String symbol);

  OrderRecord? orderById(String id);

  TradeResult placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  });
}
