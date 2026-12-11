import 'package:flutter/foundation.dart';
import 'package:trading_app/data/app_state_store.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/repositories.dart';

class WatchlistRepositoryImpl extends ChangeNotifier
    implements WatchlistRepository {
  WatchlistRepositoryImpl(this._store);

  final AppStateStore _store;
  int _sequence = 0;

  @override
  List<Watchlist> get watchlists => List.unmodifiable(_store.state.watchlists);

  @override
  Watchlist? get active {
    final id = _store.state.activeWatchlistId;
    for (final watchlist in _store.state.watchlists) {
      if (watchlist.id == id) return watchlist;
    }
    if (_store.state.watchlists.isEmpty) return null;
    return _store.state.watchlists.first;
  }

  @override
  void select(String id) {
    if (_store.state.activeWatchlistId == id) return;
    if (!_store.state.watchlists.any((watchlist) => watchlist.id == id)) return;
    _store.state.activeWatchlistId = id;
    _commit();
  }

  @override
  String? validateName(String raw, {String? ignoreId}) {
    final name = raw.trim();
    if (name.isEmpty) return 'Enter a name.';
    if (name.length > 32) return 'Use 32 characters or fewer.';
    final taken = _store.state.watchlists.any(
      (watchlist) =>
          watchlist.id != ignoreId &&
          watchlist.name.toLowerCase() == name.toLowerCase(),
    );
    if (taken) return 'A watchlist named $name already exists.';
    return null;
  }

  @override
  String? create(String name) {
    final error = validateName(name);
    if (error != null) return error;
    if (_store.state.watchlists.length >= maxWatchlists) {
      return 'You can create up to $maxWatchlists watchlists.';
    }
    final watchlist = Watchlist(
      id: _newId(),
      name: name.trim(),
      symbols: const [],
    );
    _store.state.watchlists = [..._store.state.watchlists, watchlist];
    _store.state.activeWatchlistId = watchlist.id;
    _commit();
    return null;
  }

  @override
  String? rename(String id, String name) {
    final error = validateName(name, ignoreId: id);
    if (error != null) return error;
    final current = _byId(id);
    if (current == null) return 'Watchlist not found.';
    _replace(current.copyWith(name: name.trim()));
    return null;
  }

  @override
  void delete(String id) {
    final remaining = [
      for (final watchlist in _store.state.watchlists)
        if (watchlist.id != id) watchlist,
    ];
    if (remaining.length == _store.state.watchlists.length) return;
    _store.state.watchlists = remaining;
    if (_store.state.activeWatchlistId == id) {
      _store.state.activeWatchlistId = remaining.isEmpty
          ? null
          : remaining.first.id;
    }
    _commit();
  }

  @override
  String? addSymbol(String id, String symbol) {
    return insertSymbol(id, symbol, _byId(id)?.symbols.length ?? 0);
  }

  @override
  void removeSymbol(String id, String symbol) {
    final current = _byId(id);
    if (current == null || !current.symbols.contains(symbol)) return;
    _replace(
      current.copyWith(
        symbols: [
          for (final item in current.symbols)
            if (item != symbol) item,
        ],
      ),
    );
  }

  @override
  String? insertSymbol(String id, String symbol, int index) {
    if (!StockCatalog.contains(symbol)) return 'Unknown stock.';
    final current = _byId(id);
    if (current == null) return 'Watchlist not found.';
    if (current.symbols.contains(symbol)) return null;
    final symbols = [...current.symbols];
    symbols.insert(index.clamp(0, symbols.length).toInt(), symbol);
    _replace(current.copyWith(symbols: symbols));
    return null;
  }

  @override
  void reorder(String id, int oldIndex, int newIndex) {
    // ReorderableListView counts the item's original slot in newIndex.
    if (newIndex > oldIndex) newIndex -= 1;
    final current = _byId(id);
    if (current == null) return;
    if (oldIndex == newIndex) return;
    final symbols = [...current.symbols];
    if (oldIndex < 0 || oldIndex >= symbols.length) return;
    if (newIndex < 0 || newIndex >= symbols.length) return;
    final symbol = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, symbol);
    _replace(current.copyWith(symbols: symbols));
  }

  Watchlist? _byId(String id) {
    for (final watchlist in _store.state.watchlists) {
      if (watchlist.id == id) return watchlist;
    }
    return null;
  }

  void _replace(Watchlist next) {
    final lists = [..._store.state.watchlists];
    final index = lists.indexWhere((watchlist) => watchlist.id == next.id);
    if (index < 0) return;
    lists[index] = next;
    _store.state.watchlists = lists;
    _commit();
  }

  void _commit() {
    _store.save();
    notifyListeners();
  }

  String _newId() =>
      'wl_${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';
}
