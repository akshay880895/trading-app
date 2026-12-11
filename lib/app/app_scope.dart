import 'package:flutter/widgets.dart';
import 'package:trading_app/app/shell_controller.dart';
import 'package:trading_app/domain/repositories.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required this.shell,
    required super.child,
  });

  final MarketRepository feed;
  final WatchlistRepository watchlists;
  final PortfolioRepository portfolio;
  final ShellController shell;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return feed != oldWidget.feed ||
        watchlists != oldWidget.watchlists ||
        portfolio != oldWidget.portfolio ||
        shell != oldWidget.shell;
  }
}
