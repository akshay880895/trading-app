import 'package:trading_app/data/app_snapshot.dart';
import 'package:trading_app/data/key_value_store.dart';

class AppStateStore {
  AppStateStore(KeyValueStore kv)
    : _kv = kv,
      state = AppSnapshot.decode(kv.getString(storageKey));

  static const storageKey = 'trading_app_state_v1';

  final KeyValueStore _kv;
  AppSnapshot state;
  Future<void> _writes = Future<void>.value();

  void save() {
    final payload = state.encode();
    _writes = _writes.then((_) async {
      try {
        await _kv.setString(storageKey, payload);
      } catch (_) {
        // A failed write keeps the in-memory book; the next edit tries again.
      }
    });
  }

  Future<void> flush() => _writes;
}
