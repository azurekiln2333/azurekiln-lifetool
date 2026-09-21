import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/life_item.dart';

abstract interface class ItemRepository {
  Future<List<LifeItem>> loadItems();

  Future<void> saveItems(List<LifeItem> items);
}

class SharedPreferencesItemRepository implements ItemRepository {
  SharedPreferencesItemRepository({SharedPreferences? preferences}) : _preferences = preferences;

  static const storageKey = 'lifetool.items.v1';
  SharedPreferences? _preferences;

  Future<SharedPreferences> get _store async => _preferences ??= await SharedPreferences.getInstance();

  @override
  Future<List<LifeItem>> loadItems() async {
    final raw = (await _store).getString(storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) throw const FormatException('Stored items must be a list');
      return decoded
          .map((entry) => LifeItem.fromJson(Map<String, dynamic>.from(entry as Map)))
          .toList();
    } on Object {
      return [];
    }
  }

  @override
  Future<void> saveItems(List<LifeItem> items) async {
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await (await _store).setString(storageKey, encoded);
  }
}
