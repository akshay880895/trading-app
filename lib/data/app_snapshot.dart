import 'dart:convert';

import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';

const defaultWatchlistId = 'wl_default';
const defaultWatchlistName = 'My Watchlist';

class AppSnapshot {
  AppSnapshot({
    required this.balancePaise,
    required this.tickRate,
    required this.activeWatchlistId,
    required this.watchlists,
    required this.holdings,
    required this.orders,
    required this.lastPricesPaise,
  });

  int balancePaise;
  int tickRate;
  String? activeWatchlistId;
  List<Watchlist> watchlists;
  Map<String, Holding> holdings;
  List<OrderRecord> orders;
  final Map<String, int> lastPricesPaise;

  static AppSnapshot fresh() {
    return AppSnapshot(
      balancePaise: initialBalancePaise,
      tickRate: defaultTickRate,
      activeWatchlistId: defaultWatchlistId,
      watchlists: [
        Watchlist(
          id: defaultWatchlistId,
          name: defaultWatchlistName,
          symbols: StockCatalog.symbols,
        ),
      ],
      holdings: {},
      orders: [],
      lastPricesPaise: {},
    );
  }

  String encode() => jsonEncode(toJson());

  Map<String, Object?> toJson() {
    return {
      'v': 1,
      'balancePaise': balancePaise,
      'tickRate': tickRate,
      'activeWatchlistId': activeWatchlistId,
      'watchlists': [
        for (final watchlist in watchlists)
          {
            'id': watchlist.id,
            'name': watchlist.name,
            'symbols': watchlist.symbols,
          },
      ],
      'holdings': [
        for (final holding in holdings.values)
          {
            'symbol': holding.symbol,
            'quantity': holding.quantity,
            'totalCostPaise': holding.totalCostPaise,
          },
      ],
      'orders': [
        for (final order in orders)
          {
            'id': order.id,
            'symbol': order.symbol,
            'side': order.side.name,
            'quantity': order.quantity,
            'pricePaise': order.pricePaise,
            'executedAt': order.executedAt.toUtc().toIso8601String(),
          },
      ],
      'lastPrices': lastPricesPaise,
    };
  }

  static AppSnapshot decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return fresh();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return fresh();
      return _fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return fresh();
    }
  }
}

AppSnapshot _fromJson(Map<String, dynamic> json) {
  final fallback = AppSnapshot.fresh();
  final balance = _asInt(json['balancePaise']);
  final tickRate = _asInt(json['tickRate']);
  final watchlists = _watchlists(json['watchlists']) ?? fallback.watchlists;
  final requestedActive = json['activeWatchlistId'];
  String? activeId = requestedActive is String ? requestedActive : null;
  if (activeId == null ||
      !watchlists.any((watchlist) => watchlist.id == activeId)) {
    activeId = watchlists.isEmpty ? null : watchlists.first.id;
  }
  return AppSnapshot(
    balancePaise: balance == null || balance < 0
        ? fallback.balancePaise
        : balance,
    tickRate: (tickRate ?? fallback.tickRate).clamp(1, 10).toInt(),
    activeWatchlistId: activeId,
    watchlists: watchlists,
    holdings: _holdings(json['holdings']),
    orders: _orders(json['orders']),
    lastPricesPaise: _prices(json['lastPrices']),
  );
}

List<Watchlist>? _watchlists(Object? raw) {
  if (raw == null) return null;
  if (raw is! List) return null;
  final watchlists = <Watchlist>[];
  final seenIds = <String>{};
  for (final item in raw) {
    if (item is! Map) continue;
    final id = item['id'];
    final name = item['name'];
    final symbols = item['symbols'];
    if (id is! String || id.isEmpty || !seenIds.add(id)) continue;
    if (name is! String || name.trim().isEmpty) continue;
    final cleaned = <String>[];
    if (symbols is List) {
      for (final symbol in symbols) {
        if (symbol is String &&
            StockCatalog.contains(symbol) &&
            !cleaned.contains(symbol)) {
          cleaned.add(symbol);
        }
      }
    }
    watchlists.add(Watchlist(id: id, name: name.trim(), symbols: cleaned));
  }
  return watchlists;
}

Map<String, Holding> _holdings(Object? raw) {
  final holdings = <String, Holding>{};
  if (raw is! List) return holdings;
  for (final item in raw) {
    if (item is! Map) continue;
    final symbol = item['symbol'];
    final quantity = _asInt(item['quantity']);
    final cost = _asInt(item['totalCostPaise']);
    if (symbol is! String || !StockCatalog.contains(symbol)) continue;
    if (quantity == null || quantity <= 0 || cost == null || cost < 0) continue;
    holdings[symbol] = Holding(
      symbol: symbol,
      quantity: quantity,
      totalCostPaise: cost,
    );
  }
  return holdings;
}

List<OrderRecord> _orders(Object? raw) {
  final orders = <OrderRecord>[];
  if (raw is! List) return orders;
  final seenIds = <String>{};
  for (final item in raw) {
    if (orders.length == 100) break;
    if (item is! Map) continue;
    final id = item['id'];
    final symbol = item['symbol'];
    final side = _side(item['side']);
    final quantity = _asInt(item['quantity']);
    final price = _asInt(item['pricePaise']);
    final executedAt = _time(item['executedAt']);
    if (id is! String || id.isEmpty || !seenIds.add(id)) continue;
    if (symbol is! String || !StockCatalog.contains(symbol)) continue;
    if (side == null || quantity == null || quantity <= 0) continue;
    if (price == null || price <= 0 || executedAt == null) continue;
    orders.add(
      OrderRecord(
        id: id,
        symbol: symbol,
        side: side,
        quantity: quantity,
        pricePaise: price,
        executedAt: executedAt,
      ),
    );
  }
  return orders;
}

Map<String, int> _prices(Object? raw) {
  final prices = <String, int>{};
  if (raw is! Map) return prices;
  for (final entry in raw.entries) {
    final symbol = entry.key;
    if (symbol is! String || !StockCatalog.contains(symbol)) continue;
    final paise = _asInt(entry.value);
    if (paise == null || paise <= 0) continue;
    prices[symbol] = paise;
  }
  return prices;
}

OrderSide? _side(Object? raw) {
  if (raw == 'buy') return OrderSide.buy;
  if (raw == 'sell') return OrderSide.sell;
  return null;
}

DateTime? _time(Object? raw) {
  if (raw is! String) return null;
  try {
    return DateTime.parse(raw);
  } catch (_) {
    return null;
  }
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}
