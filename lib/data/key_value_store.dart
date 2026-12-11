abstract class KeyValueStore {
  String? getString(String key);

  Future<void> setString(String key, String value);
}

class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? seed])
    : _data = Map<String, String>.of(seed ?? const {});

  final Map<String, String> _data;

  @override
  String? getString(String key) => _data[key];

  @override
  Future<void> setString(String key, String value) async {
    _data[key] = value;
  }
}
