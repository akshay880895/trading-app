import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/shell_controller.dart';
import 'package:trading_app/data/app_state_store.dart';
import 'package:trading_app/data/key_value_store.dart';
import 'package:trading_app/data/market_feed.dart';
import 'package:trading_app/data/portfolio_repository_impl.dart';
import 'package:trading_app/data/prefs_store.dart';
import 'package:trading_app/data/watchlist_repository_impl.dart';

class AppDependencies {
  AppDependencies({
    required this.store,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required this.shell,
  });

  final AppStateStore store;
  final MarketFeed feed;
  final WatchlistRepositoryImpl watchlists;
  final PortfolioRepositoryImpl portfolio;
  final ShellController shell;

  static Future<AppDependencies> load() async {
    final preferences = await SharedPreferences.getInstance();
    return open(PrefsStore(preferences), startFeed: true);
  }

  static AppDependencies inMemory({Map<String, String>? seed}) {
    return open(MemoryStore(seed), startFeed: false);
  }

  static AppDependencies open(KeyValueStore store, {required bool startFeed}) {
    final state = AppStateStore(store);
    final feed = MarketFeed(state);
    if (startFeed) feed.start();
    return AppDependencies(
      store: state,
      feed: feed,
      watchlists: WatchlistRepositoryImpl(state),
      portfolio: PortfolioRepositoryImpl(state, feed),
      shell: ShellController(),
    );
  }
}
