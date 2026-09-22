import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/life_item.dart';
import '../models/life_workspace.dart';
import 'local_json_file_store.dart';

class WorkspaceRepository {
  WorkspaceRepository({
    LocalJsonFileStore? fileStore,
    SharedPreferences? preferences,
  })  : _fileStore = fileStore ?? createLocalJsonFileStore(),
        _preferences = preferences;

  static const workspaceFileName = 'workspace.json';
  static const legacyItemsFileName = 'items.json';
  static const legacyItemsKey = 'lifetool.items.v1';
  static const workspacePreferencesKey = 'lifetool.workspace.v1';
  static const storageTimeout = Duration(seconds: 3);

  final LocalJsonFileStore _fileStore;
  SharedPreferences? _preferences;
  bool fileStorageUnavailable = false;
  bool preferencesUnavailable = false;
  LifeWorkspace? _cachedWorkspace;

  bool get usingMemoryFallback =>
      fileStorageUnavailable && preferencesUnavailable;

  Future<SharedPreferences?> get _store async {
    if (preferencesUnavailable) return null;
    try {
      return _preferences ??= await SharedPreferences.getInstance().timeout(
        storageTimeout,
      );
    } on Object {
      preferencesUnavailable = true;
      return null;
    }
  }

  Future<String?> _readFile(String fileName) async {
    if (!_fileStore.isSupported || fileStorageUnavailable) return null;
    try {
      return await _fileStore.readFile(fileName).timeout(storageTimeout);
    } on Object {
      fileStorageUnavailable = true;
      return null;
    }
  }

  Future<void> _writeFile(String value) async {
    if (!_fileStore.isSupported || fileStorageUnavailable) {
      throw UnsupportedError('Canonical workspace storage is unavailable');
    }
    await _fileStore.writeFile(workspaceFileName, value).timeout(storageTimeout);
  }

  Future<LifeWorkspace> loadWorkspace() async {
    if (_cachedWorkspace != null) return _cachedWorkspace!;

    final canonical = await _readFile(workspaceFileName);
    final canonicalWorkspace = _decodeWorkspace(canonical);
    if (canonicalWorkspace != null) {
      _cachedWorkspace = canonicalWorkspace;
      return canonicalWorkspace;
    }

    final legacyFile = await _readFile(legacyItemsFileName);
    final fileWorkspace = _decodeLegacy(legacyFile);
    if (fileWorkspace != null) {
      return _migrate(fileWorkspace, 'items.json');
    }

    final store = await _store;
    final workspacePreference = store?.getString(workspacePreferencesKey);
    final preferenceWorkspace = _decodeWorkspace(workspacePreference);
    if (preferenceWorkspace != null) {
      _cachedWorkspace = preferenceWorkspace;
      return preferenceWorkspace;
    }

    final legacyPreference = store?.getString(legacyItemsKey);
    final preferenceItems = _decodeLegacy(legacyPreference);
    if (preferenceItems != null) {
      return _migrate(preferenceItems, legacyItemsKey);
    }

    final empty = LifeWorkspace();
    _cachedWorkspace = empty;
    return empty;
  }

  Future<LifeWorkspace> load() => loadWorkspace();

  Future<void> saveWorkspace(LifeWorkspace workspace) async {
    final value = jsonEncode(workspace.toJson());
    _cachedWorkspace = workspace;
    if (_fileStore.isSupported && !fileStorageUnavailable) {
      try {
        await _writeFile(value);
        return;
      } on Object {
        fileStorageUnavailable = true;
      }
    }

    final store = await _store;
    if (store == null) return;
    try {
      await store.setString(workspacePreferencesKey, value);
    } on Object {
      preferencesUnavailable = true;
    }
  }

  Future<void> save(LifeWorkspace workspace) => saveWorkspace(workspace);

  Future<LifeWorkspace> _migrate(LifeWorkspace workspace, String source) async {
    final migrated = workspace.copyWith(
      migration: {
        'source': source,
        'migratedAt': DateTime.now().toUtc().toIso8601String(),
      },
    );
    _cachedWorkspace = migrated;
    try {
      await saveWorkspace(migrated);
    } on Object {
      // The in-memory result remains usable when canonical storage is unavailable.
    }
    return migrated;
  }

  static LifeWorkspace? _decodeWorkspace(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return LifeWorkspace.fromJson(Map<String, dynamic>.from(decoded));
    } on Object {
      return null;
    }
  }

  static LifeWorkspace? _decodeLegacy(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return LifeWorkspace(items: _decodeItems(decoded));
      }
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      if (map['format'] == lifeWorkspaceFormat) {
        return LifeWorkspace.fromJson(map);
      }
      if (map['format'] == 'lifetool-item-backup') {
        final rawItems = map['items'];
        if (rawItems is! List) return null;
        return LifeWorkspace(items: _decodeItems(rawItems));
      }
    } on Object {
      return null;
    }
    return null;
  }

  static List<LifeItem> _decodeItems(List<dynamic> values) {
    final ids = <String>{};
    final items = <LifeItem>[];
    for (final value in values) {
      if (value is! Map) continue;
      try {
        final item = LifeItem.fromJson(Map<String, dynamic>.from(value));
        if (ids.add(item.id)) items.add(item);
      } on Object {
        // Invalid legacy records are skipped while valid records migrate.
      }
    }
    return items;
  }
}
