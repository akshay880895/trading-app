import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/data/app_state_store.dart';
import 'package:trading_app/data/key_value_store.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';

void main() {
  test('watchlists survive restart, including order and removals', () async {
    final memory = MemoryStore();
    final first = AppDependencies.open(memory, startFeed: false);
    addTearDown(first.feed.dispose);
    final id = first.watchlists.active!.id;
    expect(first.watchlists.create('Banks'), isNull);
    final banks = first.watchlists.active!;
    expect(first.watchlists.addSymbol(banks.id, 'HDFCBANK'), isNull);
    expect(first.watchlists.addSymbol(banks.id, 'HDFCBANK'), isNull);
    expect(first.watchlists.addSymbol(banks.id, 'ICICIBANK'), isNull);
    first.watchlists.reorder(banks.id, 0, 2);
    first.watchlists.removeSymbol(id, 'TCS');
    expect(
      first.watchlists.rename(banks.id, 'My Watchlist'),
      contains('already exists'),
    );
    expect(first.watchlists.create(''), 'Enter a name.');
    await first.store.flush();

    final restored = AppDependencies.open(memory, startFeed: false);
    addTearDown(restored.feed.dispose);
    final restoredBanks = restored.watchlists.watchlists.firstWhere(
      (w) => w.name == 'Banks',
    );
    expect(restoredBanks.symbols, ['ICICIBANK', 'HDFCBANK']);
    final original = restored.watchlists.watchlists.firstWhere(
      (w) => w.id == id,
    );
    expect(original.symbols.contains('TCS'), isFalse);
    expect(restored.watchlists.active!.id, banks.id);
  });

  test('reorder uses the raw index reported by a reorderable list', () {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    expect(deps.watchlists.create('Sort'), isNull);
    final id = deps.watchlists.active!.id;
    deps.watchlists.addSymbol(id, 'TCS');
    deps.watchlists.addSymbol(id, 'INFY');
    deps.watchlists.addSymbol(id, 'SBIN');
    deps.watchlists.reorder(id, 0, 3);
    expect(deps.watchlists.active!.symbols, ['INFY', 'SBIN', 'TCS']);
    deps.watchlists.reorder(id, 2, 0);
    expect(deps.watchlists.active!.symbols, ['TCS', 'INFY', 'SBIN']);
  });

  test(
    'wallet, holdings, orders, tick rate, and last prices survive restart',
    () async {
      final memory = MemoryStore();
      final first = AppDependencies.open(memory, startFeed: false);
      addTearDown(first.feed.dispose);
      first.feed.debugSetLtp('INFY', const Money(190000));
      first.feed.setTickRate(7);
      final result = first.portfolio.placeOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 2,
      );
      expect(result, isA<Object>());
      await first.store.flush();

      final restored = AppDependencies.open(memory, startFeed: false);
      addTearDown(restored.feed.dispose);
      expect(restored.portfolio.balance.paise, initialBalancePaise - 380000);
      expect(restored.portfolio.holdingFor('INFY')!.quantity, 2);
      expect(restored.portfolio.holdingFor('INFY')!.totalCostPaise, 380000);
      expect(restored.portfolio.orders, hasLength(1));
      expect(restored.portfolio.orders.single.pricePaise, 190000);
      expect(restored.feed.tickRate, 7);
      expect(restored.feed.current('INFY').ltp.paise, 190000);
      expect(
        restored.feed.current('INFY').previousClose.paise,
        StockCatalog.openPaiseOf('INFY'),
      );

      restored.portfolio.placeOrder(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 2,
      );
      await restored.store.flush();
      final closed = AppDependencies.open(memory, startFeed: false);
      addTearDown(closed.feed.dispose);
      expect(closed.portfolio.holdingFor('INFY'), isNull);
      expect(closed.portfolio.orders, hasLength(2));
      expect(closed.portfolio.balance.paise, initialBalancePaise);
    },
  );

  test('corrupt storage falls back to a fresh book', () {
    final deps = AppDependencies.open(
      MemoryStore({AppStateStore.storageKey: '{'}),
      startFeed: false,
    );
    addTearDown(deps.feed.dispose);
    expect(deps.portfolio.balance.paise, initialBalancePaise);
    expect(deps.watchlists.active!.name, 'My Watchlist');
    expect(deps.watchlists.active!.symbols, StockCatalog.symbols);
  });

  test('the same symbol can live in two watchlists', () {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    final original = deps.watchlists.active!;
    deps.watchlists.create('Also');
    final second = deps.watchlists.active!;
    deps.watchlists.addSymbol(second.id, 'RELIANCE');
    expect(original.symbols.contains('RELIANCE'), isTrue);
    expect(
      deps.watchlists.watchlists.firstWhere((w) => w.id == second.id).symbols,
      ['RELIANCE'],
    );
  });
}
