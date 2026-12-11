import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/presentation/holdings/holdings_page.dart';
import 'package:trading_app/presentation/ticket/ticket_page.dart';
import 'package:trading_app/presentation/widgets/live_quote.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'saved watchlist is on screen and a row opens a prefilled ticket',
    (tester) async {
      final deps = AppDependencies.inMemory();
      addTearDown(deps.feed.dispose);
      await tester.pumpWidget(TradingApp(dependencies: deps));

      expect(find.text('My Watchlist'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text(formatMoney(const Money(128450))), findsWidgets);

      await tester.tap(find.text('RELIANCE'));
      await tester.pumpAndSettle();
      expect(find.text('Reliance Industries'), findsOneWidget);
      expect(find.text('Buy RELIANCE'), findsOneWidget);
      expect(
        find.text(formatMoney(Money(initialBalancePaise))),
        findsOneWidget,
      );
    },
  );

  testWidgets('quantity and balance errors block submit', (tester) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    await tester.pumpWidget(
      TradingApp(
        dependencies: deps,
        home: const TicketPage(symbol: 'RELIANCE'),
      ),
    );

    Future<void> enter(String value) async {
      await tester.enterText(find.byKey(const ValueKey('quantity')), value);
      await tester.pump();
    }

    await enter('1.5');
    expect(find.text('Quantity must be a whole number.'), findsOneWidget);
    await enter('-2');
    expect(find.text('Quantity must be greater than 0.'), findsOneWidget);
    await enter('0');
    expect(find.text('Quantity must be greater than 0.'), findsOneWidget);
    await enter('100000');
    expect(find.textContaining('Insufficient balance'), findsOneWidget);

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(deps.portfolio.orders, isEmpty);

    await enter('2');
    deps.feed.debugSetLtp('RELIANCE', const Money(100000));
    await tester.pump();
    expect(find.text('₹2,000.00'), findsWidgets);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '2',
    );
  });

  testWidgets('buy and sell update holdings, wallet, and orders', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    await tester.pumpWidget(TradingApp(dependencies: deps));

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('quantity')), '2');
    await tester.pump();
    await tester.ensureVisible(find.text('Buy RELIANCE'));
    await tester.tap(find.text('Buy RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Bought RELIANCE'), findsOneWidget);
    expect(deps.portfolio.balance.paise, initialBalancePaise - 128450 * 2);
    expect(find.text(formatMoney(deps.portfolio.balance)), findsOneWidget);
    expect(find.text('₹2,569.00'), findsOneWidget);

    await tester.tap(find.text('View holdings'));
    await tester.pumpAndSettle();
    expect(find.text('2 × ₹1,284.50'), findsOneWidget);

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('quantity')), '5');
    await tester.pump();
    expect(
      find.text('Only 2 shares of RELIANCE available to sell.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const ValueKey('quantity')), '2');
    await tester.pump();
    await tester.ensureVisible(find.text('Sell RELIANCE'));
    await tester.tap(find.text('Sell RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.text('Position closed'), findsOneWidget);
    expect(deps.portfolio.holdingFor('RELIANCE'), isNull);
    expect(deps.portfolio.balance.paise, initialBalancePaise);

    await tester.tap(find.text('View orders'));
    await tester.pumpAndSettle();
    expect(find.text('BUY'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
  });

  testWidgets('reordered rows keep the price of their own symbol', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    final active = deps.watchlists.active!;
    for (final symbol in [...active.symbols]) {
      if (symbol != 'RELIANCE' && symbol != 'TCS') {
        deps.watchlists.removeSymbol(active.id, symbol);
      }
    }
    deps.feed.debugSetLtp('RELIANCE', const Money(111111));
    deps.feed.debugSetLtp('TCS', const Money(222222));

    await tester.pumpWidget(TradingApp(dependencies: deps));
    expect(
      tester
          .widgetList<LiveQuoteTile>(find.byType(LiveQuoteTile))
          .map((tile) => tile.symbol)
          .toList(),
      ['RELIANCE', 'TCS'],
    );

    deps.watchlists.reorder(active.id, 0, 2);
    await tester.pump();
    expect(
      tester
          .widgetList<LiveQuoteTile>(find.byType(LiveQuoteTile))
          .map((tile) => tile.symbol)
          .toList(),
      ['TCS', 'RELIANCE'],
    );

    deps.feed.debugSetLtp('RELIANCE', const Money(333333));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('RELIANCE')),
        matching: find.text('₹3,333.33'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('TCS')),
        matching: find.text('₹3,333.33'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('TCS')),
        matching: find.text('₹2,222.22'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('pressing and dragging a row reorders the watchlist', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    final active = deps.watchlists.active!;
    for (final symbol in [...active.symbols]) {
      if (symbol != 'RELIANCE' && symbol != 'TCS') {
        deps.watchlists.removeSymbol(active.id, symbol);
      }
    }

    await tester.pumpWidget(TradingApp(dependencies: deps));
    await tester.pump();

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('RELIANCE')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(
      tester.getCenter(find.text('TCS')) + const Offset(0, 80),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(deps.watchlists.active!.symbols, ['TCS', 'RELIANCE']);
    expect(
      tester
          .widgetList<LiveQuoteTile>(find.byType(LiveQuoteTile))
          .map((tile) => tile.symbol)
          .toList(),
      ['TCS', 'RELIANCE'],
    );
  });

  testWidgets('two tiles for one symbol show the same live price', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    await tester.pumpWidget(
      TradingApp(
        dependencies: deps,
        home: const Scaffold(
          body: Column(
            children: [
              LiveQuoteTile(symbol: 'INFY'),
              LiveQuoteTile(symbol: 'INFY'),
            ],
          ),
        ),
      ),
    );
    deps.feed.debugSetLtp('INFY', const Money(150000));
    await tester.pump();
    expect(find.text('₹1,500.00'), findsNWidgets(2));
  });

  testWidgets('holdings P&L sort and summary follow ticks', (tester) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    deps.portfolio.placeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 1,
    );
    deps.portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
    deps.feed.debugSetLtp('RELIANCE', const Money(200000));
    deps.feed.debugSetLtp('TCS', const Money(100000));

    await tester.pumpWidget(
      TradingApp(dependencies: deps, home: const HoldingsPage()),
    );
    expect(
      tester
          .widgetList<HoldingRow>(find.byType(HoldingRow))
          .map((row) => row.holding.symbol),
      ['RELIANCE', 'TCS'],
    );

    final before = _shownTotal(deps);
    expect(find.text(formatMoney(Money(before), signed: true)), findsOneWidget);

    deps.feed.debugSetLtp('RELIANCE', const Money(1000));
    deps.feed.debugSetLtp('TCS', const Money(900000));
    await tester.pump();
    expect(
      tester
          .widgetList<HoldingRow>(find.byType(HoldingRow))
          .map((row) => row.holding.symbol),
      ['TCS', 'RELIANCE'],
    );
    expect(
      find.text(formatMoney(Money(_shownTotal(deps)), signed: true)),
      findsOneWidget,
    );

    await tester.tap(find.text('Symbol'));
    await tester.pump();
    expect(
      tester
          .widgetList<HoldingRow>(find.byType(HoldingRow))
          .map((row) => row.holding.symbol),
      ['RELIANCE', 'TCS'],
    );
  });

  testWidgets('market keeps scrolling prices current', (tester) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    tester.view.physicalSize = const Size(400, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(TradingApp(dependencies: deps));
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    deps.feed.debugSetLtp('AXISBANK', const Money(250000));
    await tester.scrollUntilVisible(
      find.text('AXISBANK'),
      120,
      scrollable: find.byType(Scrollable),
    );
    await tester.pump();
    expect(find.text('₹2,500.00'), findsWidgets);
  });

  testWidgets('empty states, a new watchlist, and narrow layouts', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(TradingApp(dependencies: deps));
    await tester.tap(find.byTooltip('Watchlist actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New watchlist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.text('Enter a name.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Banks');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Banks'), findsWidgets);
    expect(find.text('This watchlist is empty'), findsOneWidget);
    await tester.tap(find.text('Add stocks'));
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.text('HDFC Bank'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.text('No holdings yet'), findsOneWidget);
    expect(find.text(formatMoney(Money(initialBalancePaise))), findsOneWidget);

    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);

    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    expect(find.text('20 ticks/s feed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an up tick flashes green and a down tick flashes red', (
    tester,
  ) async {
    final deps = AppDependencies.inMemory();
    addTearDown(deps.feed.dispose);
    final active = deps.watchlists.active!;
    for (final symbol in [...active.symbols]) {
      if (symbol != 'RELIANCE') {
        deps.watchlists.removeSymbol(active.id, symbol);
      }
    }

    await tester.pumpWidget(TradingApp(dependencies: deps));
    final open = deps.feed.current('RELIANCE').ltp.paise;

    deps.feed.debugSetLtp('RELIANCE', Money(open + 50));
    await tester.pump();
    expect(_flashColor(tester), AppTheme.upFlash);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_flashColor(tester), Colors.transparent);

    deps.feed.debugSetLtp('RELIANCE', Money(open - 50));
    await tester.pump();
    expect(_flashColor(tester), AppTheme.downFlash);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}

Color? _flashColor(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byKey(const ValueKey('RELIANCE')),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (container.decoration! as BoxDecoration).color;
}

int _shownTotal(AppDependencies deps) {
  var pnl = 0;
  for (final holding in deps.portfolio.holdings) {
    pnl +=
        holding.quantity * deps.feed.current(holding.symbol).ltp.paise -
        holding.totalCostPaise;
  }
  return pnl;
}
