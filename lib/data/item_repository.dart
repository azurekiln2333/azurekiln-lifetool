import 'package:shared_preferences/shared_preferences.dart';

import '../models/life_item.dart';
import 'workspace_repository.dart';

abstract interface class ItemRepository {
  Future<List<LifeItem>> loadItems();

  Future<void> saveItems(List<LifeItem> items);
}

class SharedPreferencesItemRepository implements ItemRepository {
  SharedPreferencesItemRepository({
    SharedPreferences? preferences,
    WorkspaceRepository? workspaceRepository,
  }) : _workspaceRepository = workspaceRepository ??
           WorkspaceRepository(preferences: preferences);

  static const storageKey = WorkspaceRepository.legacyItemsKey;
  final WorkspaceRepository _workspaceRepository;

  WorkspaceRepository get workspaceRepository => _workspaceRepository;
  List<LifeItem> _memoryItems = [];

  bool get usingMemoryFallback =>
      _workspaceRepository.usingMemoryFallback;

  @override
  Future<List<LifeItem>> loadItems() async {
    try {
      final workspace = await _workspaceRepository.loadWorkspace();
      final items = workspace.items;
      _memoryItems = items;
      return [...items];
    } on Object {
      return [..._memoryItems];
    }
  }

  @override
  Future<void> saveItems(List<LifeItem> items) async {
    _memoryItems = [...items];
    try {
      final workspace = await _workspaceRepository.loadWorkspace();
      await _workspaceRepository.saveWorkspace(workspace.copyWith(items: items));
    } on Object {
      // The in-memory adapter remains usable when local persistence fails.
    }
  }
}
