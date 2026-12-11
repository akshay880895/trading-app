import 'package:flutter/foundation.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/app_state_store.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/repositories.dart';
import 'package:trading_app/domain/trading.dart';

class PortfolioRepositoryImpl extends ChangeNotifier
    implements PortfolioRepository {
  PortfolioRepositoryImpl(
    this._store,
    this._market, {
    DateTime Function()? clock,
    String Function()? ids,
  }) : _clock = clock ?? DateTime.now,
       _ids = ids ?? _nextId;

  final AppStateStore _store;
  final MarketRepository _market;
  final DateTime Function() _clock;
  final String Function() _ids;
  static int _sequence = 0;

  static String _nextId() =>
      'ord_${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  @override
  Money get balance => Money(_store.state.balancePaise);

  @override
  List<Holding> get holdings => List.unmodifiable(_store.state.holdings.values);

  @override
  List<OrderRecord> get orders => List.unmodifiable(_store.state.orders);

  @override
  Holding? holdingFor(String symbol) => _store.state.holdings[symbol];

  @override
  OrderRecord? orderById(String id) {
    for (final order in _store.state.orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  @override
  TradeResult placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) {
    if (!StockCatalog.contains(symbol)) {
      return const TradeFailure('Unknown stock.');
    }
    final result = OrderExecutor.execute(
      balancePaise: _store.state.balancePaise,
      holding: _store.state.holdings[symbol],
      quote: _market.current(symbol),
      side: side,
      quantity: quantity,
      executedAt: _clock(),
      orderId: _ids(),
    );
    if (result is! TradeSuccess) return result;

    _store.state.balancePaise = result.balancePaise;
    final holdings = Map<String, Holding>.of(_store.state.holdings);
    final next = result.holding;
    if (next == null) {
      holdings.remove(symbol);
    } else {
      holdings[symbol] = next;
    }
    _store.state.holdings = holdings;
    final orders = [result.order, ..._store.state.orders];
    if (orders.length > 100) {
      orders.removeRange(100, orders.length);
    }
    _store.state.orders = orders;
    _store.save();
    notifyListeners();
    return result;
  }
}
