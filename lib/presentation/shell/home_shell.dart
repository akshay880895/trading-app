import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/presentation/holdings/holdings_page.dart';
import 'package:trading_app/presentation/market/market_page.dart';
import 'package:trading_app/presentation/orders/orders_page.dart';
import 'package:trading_app/presentation/watchlist/watchlist_page.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    return ListenableBuilder(
      listenable: shell,
      builder: (context, child) {
        final page = switch (shell.index) {
          0 => const WatchlistPage(),
          1 => const MarketPage(),
          2 => const HoldingsPage(),
          _ => const OrdersPage(),
        };
        return Scaffold(
          body: page,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.index,
            onDestinationSelected: shell.select,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.bookmark_border),
                selectedIcon: Icon(Icons.bookmark),
                label: 'Watchlist',
              ),
              NavigationDestination(
                icon: Icon(Icons.show_chart),
                selectedIcon: Icon(Icons.show_chart),
                label: 'Market',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet),
                label: 'Holdings',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Orders',
              ),
            ],
          ),
        );
      },
    );
  }
}
