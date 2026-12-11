import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/app_state_store.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/repositories.dart';

Duration tickInterval(int ticksPerSecondPerStock, int symbolCount) {
  final total = ticksPerSecondPerStock * symbolCount;
  if (total <= 0) return const Duration(days: 1);
  return Duration(microseconds: (1000000 / total).round());
}

class PriceStepper {
  static Money step({
    required Money ltp,
    required Money anchor,
    required Random random,
  }) {
    var low = (anchor.paise * 85) ~/ 100;
    var high = (anchor.paise * 115) ~/ 100;
    if (low < 1) low = 1;
    if (high <= low) high = low + 1;

    final basisPoints = 1 + random.nextInt(8);
    var delta = (ltp.paise * basisPoints) ~/ 10000;
    if (delta < 1) delta = 1;
    final pull = (anchor.paise - ltp.paise) ~/ 4000;
    final signed = random.nextBool() ? delta : -delta;
    var next = ltp.paise + signed + pull;
    if (next < low) next = low;
    if (next > high) next = high;
    if (next == ltp.paise) {
      next = ltp.paise >= high ? ltp.paise - 1 : ltp.paise + 1;
    }
    if (next < 1) next = 1;
    return Money(next);
  }
}

/// Single price source for the app. Each symbol has its own [ValueNotifier],
/// so a tick rebuilds only the widgets listening to that symbol.
class MarketFeed extends ChangeNotifier implements MarketRepository {
  MarketFeed(this._store, {Random? random}) : _random = random ?? Random() {
    for (final stock in StockCatalog.all) {
      final last =
          _store.state.lastPricesPaise[stock.symbol] ?? stock.openPaise;
      _quotes[stock.symbol] = ValueNotifier(
        StockQuote(
          symbol: stock.symbol,
          ltp: Money(last),
          previousClose: Money(stock.openPaise),
        ),
      );
    }
    _rate = _store.state.tickRate.clamp(1, 10).toInt();
  }

  final AppStateStore _store;
  final Random _random;
  final Map<String, ValueNotifier<StockQuote>> _quotes = {};
  Timer? _timer;
  Timer? _persistTimer;
  int _cursor = 0;
  int _rate = defaultTickRate;
  bool _running = false;
  bool _disposed = false;

  @override
  List<String> get symbols => StockCatalog.symbols;

  @override
  int get tickRate => _rate;

  @override
  StockQuote current(String symbol) => watch(symbol).value;

  @override
  ValueListenable<StockQuote> watch(String symbol) {
    final listenable = _quotes[symbol];
    if (listenable == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Not in the market feed');
    }
    return listenable;
  }

  void start() {
    if (_disposed) return;
    _running = true;
    _arm();
  }

  @override
  void setTickRate(int ticksPerSecondPerStock) {
    if (_disposed) return;
    final next = ticksPerSecondPerStock.clamp(1, 10).toInt();
    if (next == _rate) return;
    _rate = next;
    _store.state.tickRate = next;
    _store.save();
    if (_running) _arm();
    notifyListeners();
  }

  void debugSetLtp(String symbol, Money ltp) {
    if (_disposed || ltp.paise <= 0) return;
    final quote = watch(symbol).value;
    if (quote.ltp == ltp) return;
    _quotes[symbol]!.value = quote.copyWith(ltp: ltp);
    _store.state.lastPricesPaise[symbol] = ltp.paise;
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer.periodic(
      tickInterval(_rate, symbols.length),
      (_) => _tick(),
    );
  }

  void _tick() {
    if (_disposed || symbols.isEmpty) return;
    final symbol = symbols[_cursor];
    _cursor = (_cursor + 1) % symbols.length;
    final quote = _quotes[symbol]!.value;
    final next = PriceStepper.step(
      ltp: quote.ltp,
      anchor: quote.previousClose,
      random: _random,
    );
    _quotes[symbol]!.value = quote.copyWith(ltp: next);
    _store.state.lastPricesPaise[symbol] = next.paise;
    _persistTimer ??= Timer(const Duration(seconds: 2), () {
      _persistTimer = null;
      if (!_disposed) _store.save();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _running = false;
    _timer?.cancel();
    _persistTimer?.cancel();
    for (final quote in _quotes.values) {
      quote.dispose();
    }
    super.dispose();
  }
}
