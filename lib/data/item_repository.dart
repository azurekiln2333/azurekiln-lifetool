import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/life_item.dart';
import 'local_json_file_store.dart';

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
  final LocalJsonFileStore _fileStore = createLocalJsonFileStore();
  List<LifeItem> _memoryItems = [];
  bool _fileStorageUnavailable = false;
  bool _preferencesUnavailable = false;

  bool get usingMemoryFallback =>
      _fileStorageUnavailable && _preferencesUnavailable;

  Future<String?> _readFile() async {
    if (!_fileStore.isSupported || _fileStorageUnavailable) return null;
    try {
      return await _fileStore.read().timeout(storageTimeout);
    } on Object {
      _fileStorageUnavailable = true;
      return null;
    }
  }

  Future<SharedPreferences?> get _store async {
    if (_preferencesUnavailable) return null;
    try {
      return _preferences ??= await SharedPreferences.getInstance().timeout(
        storageTimeout,
      );
    } on Object {
      _preferencesUnavailable = true;
      return null;
    }
  }

  List<LifeItem> _decodeItems(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored items must be a list');
    }
    return decoded
        .map(
          (entry) => LifeItem.fromJson(Map<String, dynamic>.from(entry as Map)),
        )
        .toList();
  }

  @override
  Future<List<LifeItem>> loadItems() async {
    final fileRaw = await _readFile();
    if (_fileStore.isSupported && !_fileStorageUnavailable) {
      if (fileRaw == null || fileRaw.isEmpty) return [..._memoryItems];
      try {
        final items = _decodeItems(fileRaw);
        _memoryItems = items;
        return [...items];
      } on Object {
        return [..._memoryItems];
      }
    }

    final store = await _store;
    if (store == null) return [..._memoryItems];
    final raw = store.getString(storageKey);
    if (raw == null || raw.isEmpty) return [..._memoryItems];

    try {
      final items = _decodeItems(raw);
      _memoryItems = items;
      return [...items];
    } on Object {
      return [..._memoryItems];
    }
  }

  @override
  Future<void> saveItems(List<LifeItem> items) async {
    _memoryItems = [...items];
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());

    if (_fileStore.isSupported && !_fileStorageUnavailable) {
      try {
        await _fileStore.write(encoded).timeout(storageTimeout);
        return;
      } on Object {
        _fileStorageUnavailable = true;
      }
    }

    final store = await _store;
    if (store == null) return;
    try {
      await store.setString(storageKey, encoded);
    } on Object {
      _preferencesUnavailable = true;
    }
  }
}
