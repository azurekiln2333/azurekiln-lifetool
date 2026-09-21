import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/life_item.dart';

abstract interface class ItemRepository {
  Future<List<LifeItem>> loadItems();

  Future<void> saveItems(List<LifeItem> items);
}

class SharedPreferencesItemRepository implements ItemRepository {
  SharedPreferencesItemRepository({SharedPreferences? preferences})
    : _preferences = preferences;

  static const storageKey = 'lifetool.items.v1';
  static const storageTimeout = Duration(seconds: 3);
  SharedPreferences? _preferences;
  List<LifeItem> _memoryItems = [];
  bool _storageUnavailable = false;

  bool get usingMemoryFallback => _storageUnavailable;

  Future<SharedPreferences?> get _store async {
    if (_storageUnavailable) return null;
    try {
      return _preferences ??= await SharedPreferences.getInstance().timeout(
        storageTimeout,
      );
    } on Object {
      _storageUnavailable = true;
      return null;
    }
  }

  @override
  Future<List<LifeItem>> loadItems() async {
    final store = await _store;
    if (store == null) return [..._memoryItems];
    final raw = store.getString(storageKey);
    if (raw == null || raw.isEmpty) return [..._memoryItems];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Stored items must be a list');
      }
      final items = decoded
          .map(
            (entry) =>
                LifeItem.fromJson(Map<String, dynamic>.from(entry as Map)),
          )
          .toList();
      _memoryItems = items;
      return [...items];
    } on Object {
      return [..._memoryItems];
    }
  }

  @override
  Future<void> saveItems(List<LifeItem> items) async {
    _memoryItems = [...items];
    final store = await _store;
    if (store == null) return;
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    try {
      await store.setString(storageKey, encoded);
    } on Object {
      _storageUnavailable = true;
    }
  }
}
