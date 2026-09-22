import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/item_repository.dart';
import '../data/workspace_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../models/life_workspace.dart';
import '../services/image_asset_provider.dart';
import '../services/image_asset_store.dart';
import '../services/life_assistant_insights.dart';
import '../services/item_insights.dart';
import '../services/item_transfer_service.dart';
import 'garden_page.dart';
import 'home_records_page.dart';
import 'item_detail_page.dart';
import 'item_editor_page.dart';
import 'reminder_page.dart';
import 'settings_page.dart';
import 'task_page.dart';
import 'vehicle_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    required this.repository,
    this.workspaceRepository,
    this.onLocaleChanged,
    super.key,
  });

  final ItemRepository repository;
  final WorkspaceRepository? workspaceRepository;
  final ValueChanged<Locale>? onLocaleChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<LifeItem> _items = [];
  LifeWorkspace _workspace = LifeWorkspace();
  LifeCategory? _selectedCategory;
  String? _selectedLocation;
  ItemSortMode _sortMode = ItemSortMode.updated;
  bool _showFavoritesOnly = false;
  bool _showArchived = false;
  String _query = '';
  bool _loading = true;
  int _currentIndex = 0;
  String? _loadError;
  late final WorkspaceRepository _workspaceRepository =
      widget.workspaceRepository ??
      (widget.repository is SharedPreferencesItemRepository
          ? (widget.repository as SharedPreferencesItemRepository)
                .workspaceRepository
          : WorkspaceRepository());

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final items = await widget.repository.loadItems().timeout(
        const Duration(seconds: 5),
      );
      var workspace = await _workspaceRepository.loadWorkspace();
      if (!_sameItemIds(workspace.items, items)) {
        workspace = workspace.copyWith(items: items);
      }
      final migrated = <LifeItem>[];
      var didMigrate = false;
      for (final item in items) {
        if (item.imageBase64.isEmpty || item.imagePaths.isNotEmpty) {
          migrated.add(item);
          continue;
        }
        try {
          final path = await imageAssetStore.saveBytes(
            itemId: item.id,
            bytes: base64Decode(item.imageBase64),
            originalName: 'legacy.${item.imageMimeType.split('/').last}',
            role: 'image',
          );
          migrated.add(item.copyWith(imageBase64: '', imagePaths: [path]));
          didMigrate = true;
        } on Object {
          migrated.add(item);
        }
      }
      if (didMigrate) {
        await widget.repository.saveItems(migrated);
        workspace = workspace.copyWith(items: migrated);
      }
      if (!identical(workspace.items, items) || didMigrate) {
        await _workspaceRepository.saveWorkspace(workspace);
      }
      if (!mounted) return;
      final usingFallback =
          widget.repository is SharedPreferencesItemRepository &&
          (widget.repository as SharedPreferencesItemRepository)
              .usingMemoryFallback;
      setState(() {
        _items = migrated;
        _workspace = workspace.copyWith(items: migrated);
        _loading = false;
        _loadError = usingFallback
            ? AppLocalizations.of(context).storageUnavailable
            : null;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _items = [];
        _workspace = LifeWorkspace();
        _loading = false;
        _loadError = AppLocalizations.of(context).storageUnavailable;
      });
    }
  }

  bool _sameItemIds(List<LifeItem> left, List<LifeItem> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index].id != right[index].id) return false;
    }
    return true;
  }

  List<LifeItem> get _filteredItems {
    final query = _query.trim().toLowerCase();
    final filtered = _items.where((item) {
      final matchesCategory =
          _selectedCategory == null || item.category == _selectedCategory;
      final matchesLocation =
          _selectedLocation == null || item.location == _selectedLocation;
      final matchesFavorite = !_showFavoritesOnly || item.favorite;
      final matchesArchive = _showArchived || !item.archived;
      final searchable = '${item.name} ${item.brand} ${item.notes}'
          ' ${item.location} ${item.tags.join(' ')}'
          .toLowerCase();
      return matchesCategory &&
          matchesLocation &&
          matchesFavorite &&
          matchesArchive &&
          (query.isEmpty || searchable.contains(query));
    }).toList();
    filtered.sort((a, b) {
      switch (_sortMode) {
        case ItemSortMode.name:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case ItemSortMode.price:
          return (b.purchasePrice ?? 0).compareTo(a.purchasePrice ?? 0);
        case ItemSortMode.reminder:
          final aDate = ItemInsights.reminders([a]).firstOrNull?.date;
          final bDate = ItemInsights.reminders([b]).firstOrNull?.date;
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        case ItemSortMode.updated:
          return b.updatedAt.compareTo(a.updatedAt);
      }
    });
    return filtered;
  }

  Future<void> _openEditor([LifeItem? item]) async {
    final result = await Navigator.of(context).push<LifeItem>(
      MaterialPageRoute(builder: (_) => ItemEditorPage(item: item)),
    );
    if (result == null) return;
    final next = [..._items];
    final index = next.indexWhere((entry) => entry.id == result.id);
    if (index == -1) {
      next.insert(0, result);
    } else {
      next[index] = result;
    }
    await widget.repository.saveItems(next);
    await _workspaceRepository.saveWorkspace(_workspace.copyWith(items: next));
    if (!mounted) return;
    setState(() {
      _items = next;
      _workspace = _workspace.copyWith(items: next);
    });
    _showMessage(AppLocalizations.of(context).saved);
  }

  Future<void> _openDetail(LifeItem item) async {
    final result = await Navigator.of(context).push<ItemDetailResult>(
      MaterialPageRoute(builder: (_) => ItemDetailPage(item: item)),
    );
    if (result == null) return;
    if (result.deleted) {
      final next = _items.where((entry) => entry.id != item.id).toList();
      await widget.repository.saveItems(next);
      await _workspaceRepository.saveWorkspace(_workspace.copyWith(items: next));
      if (!mounted) return;
      setState(() {
        _items = next;
        _workspace = _workspace.copyWith(items: next);
      });
      _showMessage(AppLocalizations.of(context).deleted);
    } else if (result.item != null) {
      await _replaceItem(result.item!);
    }
  }

  Future<void> _replaceItem(LifeItem item) async {
    final next = _items
        .map((entry) => entry.id == item.id ? item : entry)
        .toList();
    await widget.repository.saveItems(next);
    await _workspaceRepository.saveWorkspace(_workspace.copyWith(items: next));
    if (!mounted) return;
    setState(() {
      _items = next;
      _workspace = _workspace.copyWith(items: next);
    });
  }

  Future<void> _saveWorkspace(LifeWorkspace workspace) async {
    await _workspaceRepository.saveWorkspace(workspace);
    if (!mounted) return;
    setState(() => _workspace = workspace);
  }

  Future<void> _openDomain(String domain) async {
    switch (domain) {
      case 'home':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => HomeRecordsPage(repository: _workspaceRepository),
          ),
        );
      case 'vehicle':
        await Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => VehicleListPage(
                vehicles: _workspace.vehicles,
                repository: _workspaceRepository,
                onChanged: (vehicles) => _saveWorkspace(
                _workspace.copyWith(vehicles: vehicles),
              ),
            ),
          ),
        );
      case 'plant':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GardenPage(repository: _workspaceRepository),
          ),
        );
      case 'task':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TaskPage(repository: _workspaceRepository),
          ),
        );
    }
    await _loadItems();
  }

  Future<void> _handleAssistantAction(AssistantCard card) async {
    if (card.kind == AssistantCardKind.task && card.action == 'open') {
      final task = _workspace.tasks.where((task) => task.id == card.recordId).firstOrNull;
      await _openDomain(task?.domain ?? 'task');
      return;
    }
    if (card.kind == AssistantCardKind.task && card.recordId != null) {
      final index = _workspace.tasks.indexWhere(
        (task) => task.id == card.recordId,
      );
      if (index != -1) {
        final task = _workspace.tasks[index];
        final repeat = RepeatRule.parse(task.repeatRule);
        final nextDue = task.dueDate == null || repeat == RepeatRule.none
            ? task.dueDate
            : repeat.advance(task.dueDate!);
        final updated = LifeTask(
          id: task.id,
          title: task.title,
          domain: task.domain,
          linkedId: task.linkedId,
          dueDate: nextDue,
          repeatRule: task.repeatRule,
          priority: task.priority,
          completed: repeat == RepeatRule.none,
          notes: task.notes,
          imagePaths: task.imagePaths,
          createdAt: task.createdAt,
        );
        final tasks = [..._workspace.tasks]..[index] = updated;
        await _saveWorkspace(_workspace.copyWith(tasks: tasks));
        return;
      }
    }
    if (card.kind == AssistantCardKind.plantWater ||
        card.kind == AssistantCardKind.plantFertilize) {
      final index = _workspace.plants.indexWhere(
        (plant) => plant.id == card.linkedId,
      );
      if (index != -1) {
        final plant = _workspace.plants[index];
        final now = DateTime.now();
        final kind = card.kind == AssistantCardKind.plantWater
            ? 'water'
            : 'fertilize';
        final updated = PlantRecord(
          id: plant.id,
          name: plant.name,
          species: plant.species,
          location: plant.location,
          light: plant.light,
          wateringIntervalDays: plant.wateringIntervalDays,
          lastWatered: kind == 'water' ? now : plant.lastWatered,
          fertilizingIntervalDays: plant.fertilizingIntervalDays,
          lastFertilized: kind == 'fertilize' ? now : plant.lastFertilized,
          plantedDate: plant.plantedDate,
          harvestDate: plant.harvestDate,
          healthNotes: plant.healthNotes,
          imagePaths: plant.imagePaths,
          careHistory: [
            ...plant.careHistory,
            PlantCareEvent(id: '$kind-${now.microsecondsSinceEpoch}', plantId: plant.id, kind: kind, date: now),
          ],
          harvestHistory: plant.harvestHistory,
          createdAt: plant.createdAt,
        );
        final plants = [..._workspace.plants]..[index] = updated;
        await _saveWorkspace(_workspace.copyWith(plants: plants));
        return;
      }
    }
    await _openDomain(
      switch (card.kind) {
        AssistantCardKind.vehicleService || AssistantCardKind.vehicleDocument => 'vehicle',
        AssistantCardKind.homeMaintenance => 'home',
        _ => 'task',
      },
    );
  }

  Future<void> _exportItems() async {
    final text = AppLocalizations.of(context);
    if (_items.isEmpty) {
      _showMessage(text.exportEmpty);
      return;
    }
    try {
      final saved = await ItemTransferService.saveBackup(_items);
      if (saved && mounted) _showMessage(text.exported);
    } on Object {
      if (mounted) _showMessage(text.operationFailed);
    }
  }

  Future<void> _importItems() async {
    final text = AppLocalizations.of(context);
    try {
      final file = await ItemTransferService.pickBackup();
      if (file == null) return;
      List<LifeItem> imported;
      if (file.name.toLowerCase().endsWith('.json')) {
        final legacyItems = ItemTransferService.decode(file.bytes);
        imported = await ItemTransferService.restoreResources(
          ImportedBackup(legacyItems, const {}),
        );
      } else {
        final backup = ItemTransferService.decodeArchive(file.bytes);
        imported = await ItemTransferService.restoreResources(backup);
      }
      if (!mounted) return;
      final shouldImport = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(text.importPreviewTitle),
          content: Text(text.importPreviewBody(imported.length)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(text.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(text.confirm),
            ),
          ],
        ),
      );
      if (shouldImport != true) return;
      final merged = ItemTransferService.merge(_items, imported);
      await widget.repository.saveItems(merged);
      if (!mounted) return;
      setState(() => _items = merged);
      _showMessage(text.imported);
    } on FormatException {
      if (mounted) _showMessage(text.invalidBackup);
    } on Object {
      if (mounted) _showMessage(text.operationFailed);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final title = switch (_currentIndex) {
      0 => text.homeTitle,
      1 => text.itemsTitle,
      2 => text.remindersTitle,
      _ => text.settingsTitle,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      floatingActionButton: _currentIndex >= 2
          ? null
          : FloatingActionButton.extended(
              onPressed: _openEditor,
              icon: const Icon(Icons.add),
              label: Text(text.addItem),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _buildCurrentTab(context),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: text.overviewNavigation,
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2),
            label: text.itemsTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.notifications_none_outlined),
            selectedIcon: const Icon(Icons.notifications),
            label: text.remindersTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: text.settingsTitle,
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTab(BuildContext context) => switch (_currentIndex) {
    0 => _buildOverviewTab(context),
    1 => _buildItemsTab(context),
    2 => ReminderPage(
      items: _items,
      workspace: _workspace,
      repository: _workspaceRepository,
      onOpenItem: _openDetail,
      onOpenDomain: _openDomain,
      onAssistantAction: _handleAssistantAction,
    ),
    _ => _buildSettingsTab(context),
  };

  Widget _buildOverviewTab(BuildContext context) {
    final text = AppLocalizations.of(context);
    final recentItems = _items.take(3).toList();
    final assistantCards = LifeAssistantInsights.cards(_workspace, limit: 6);
    return RefreshIndicator(
      onRefresh: _loadItems,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
        children: [
          if (_loadError != null) _buildStorageBanner(context),
          Text(
            text.overviewSubtitle,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          _buildQuickActions(context),
          const SizedBox(height: 20),
          _buildDomainSummary(context),
          const SizedBox(height: 24),
          _buildAssistantCards(context, assistantCards),
          const SizedBox(height: 24),
          _buildCategoryGrid(context),
          const SizedBox(height: 20),
          _buildOverviewMetrics(context),
          const SizedBox(height: 20),
          _buildUpcomingReminders(context),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                text.recentItems,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 1),
                child: Text(text.itemsTitle),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recentItems.isEmpty)
            _buildEmptyState(context)
          else
            ...recentItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildItemCard(context, item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final text = AppLocalizations.of(context);
    final actions = [
      (text.addItem, Icons.inventory_2_outlined, _openEditor),
      (text.addHome, Icons.home_work_outlined, () => _openDomain('home')),
      (text.addVehicle, Icons.directions_car_outlined, () => _openDomain('vehicle')),
      (text.addPlant, Icons.local_florist_outlined, () => _openDomain('plant')),
      (text.addTask, Icons.task_alt_outlined, () => _openDomain('task')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text.quickActions, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: actions
              .map(
                (action) => ActionChip(
                  avatar: Icon(action.$2, size: 18),
                  label: Text(action.$1),
                  onPressed: action.$3,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildDomainSummary(BuildContext context) {
    final text = AppLocalizations.of(context);
    final summaries = [
      (text.itemsTitle, _workspace.items.length, Icons.inventory_2_outlined),
      (text.homes, _workspace.homes.length, Icons.home_work_outlined),
      (text.vehicles, _workspace.vehicles.length, Icons.directions_car_outlined),
      (text.plants, _workspace.plants.length, Icons.local_florist_outlined),
      (text.tasks, _workspace.tasks.where((task) => !task.completed).length, Icons.task_alt_outlined),
    ];
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: summaries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final summary = summaries[index];
          return SizedBox(
            width: 126,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(summary.$3, size: 20),
                    Text(summary.$1, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('${summary.$2}', style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAssistantCards(
    BuildContext context,
    List<AssistantCard> cards,
  ) {
    final text = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text.todayFocus, style: Theme.of(context).textTheme.titleLarge),
            TextButton(
              onPressed: () => setState(() => _currentIndex = 2),
              child: Text(text.viewAll),
            ),
          ],
        ),
        if (cards.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(text.noAssistantWork),
              subtitle: Text(text.noAssistantWorkDescription),
            ),
          )
        else
          ...cards.map(
            (card) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(_assistantIcon(card.kind)),
                title: Text(card.title),
                subtitle: Text(_assistantSubtitle(text, card)),
                trailing: IconButton(
                  tooltip: _assistantActionLabel(text, card),
                  onPressed: () => _handleAssistantAction(card),
                  icon: Icon(_assistantActionIcon(card)),
                ),
                onTap: () => _handleAssistantAction(card.copyWithAction('open')),
              ),
            ),
          ),
      ],
    );
  }

  IconData _assistantIcon(AssistantCardKind kind) => switch (kind) {
    AssistantCardKind.task => Icons.task_alt_outlined,
    AssistantCardKind.vehicleService => Icons.build_circle_outlined,
    AssistantCardKind.vehicleDocument => Icons.badge_outlined,
    AssistantCardKind.homeMaintenance => Icons.home_repair_service_outlined,
    AssistantCardKind.plantWater => Icons.water_drop_outlined,
    AssistantCardKind.plantFertilize => Icons.grass_outlined,
  };

  IconData _assistantActionIcon(AssistantCard card) => switch (card.action) {
    'complete' => Icons.check,
    'water' => Icons.water_drop_outlined,
    'fertilize' => Icons.grass_outlined,
    _ => Icons.open_in_new_outlined,
  };

  String _assistantActionLabel(AppLocalizations text, AssistantCard card) =>
      switch (card.action) {
        'complete' => text.completeTask,
        'water' => text.waterPlant,
        'fertilize' => text.fertilizePlant,
        _ => text.open,
      };

  String _assistantSubtitle(AppLocalizations text, AssistantCard card) =>
      '${_assistantActionLabel(text, card)} · ${_formatDate(card.dueDate)}';

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Widget _buildItemsTab(BuildContext context) {
    final text = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: _loadItems,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
        children: [
          if (_loadError != null) _buildStorageBanner(context),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: text.searchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                       tooltip: text.clearSearch,
                      onPressed: () => setState(() => _query = ''),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          _buildFilters(context),
          const SizedBox(height: 16),
          if (_filteredItems.isEmpty)
            _buildEmptyState(context)
          else
            ..._filteredItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildItemCard(context, item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab(BuildContext context) {
    return SettingsPage(
      items: _items,
      loadError: _loadError,
      onImport: _importItems,
      onExport: _exportItems,
      onUpdateItem: _replaceItem,
      onLocaleChanged: widget.onLocaleChanged,
    );
  }

  Widget _buildStorageBanner(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _loadError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(BuildContext context) {
    final text = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: columns == 4 ? 1.7 : 1.35,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: LifeCategory.values.map((category) {
            final count = _items
                .where((item) => item.category == category)
                .length;
            final selected = _selectedCategory == category;
            return Card(
              color: selected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.55),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(
                  () => _selectedCategory = selected ? null : category,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        _categoryIcon(category),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      Text(
                        text.categoryLabel(category),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        text.categoryCount(count),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildOverviewMetrics(BuildContext context) {
    final text = AppLocalizations.of(context);
    final active = _items.where((item) => !item.archived).toList();
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _overviewMetric(context, text.activeItems, active.length),
          _overviewMetric(
            context,
            text.favoriteCount,
            active.where((item) => item.favorite).length,
          ),
          _overviewMetric(
            context,
            text.attachmentCount,
            ItemInsights.attachmentCount(active),
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric(BuildContext context, String label, int value) =>
      SizedBox(
        width: 138,
        child: Card(
          margin: const EdgeInsets.only(right: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('$value', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          ),
        ),
      );

  Widget _buildUpcomingReminders(BuildContext context) {
    final text = AppLocalizations.of(context);
    final reminders = ItemInsights.reminders(_items).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.upcomingTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (reminders.isEmpty)
          Text(text.noReminders)
        else
          ...reminders.map(
            (reminder) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                reminder.kind == ReminderKind.expiry
                    ? Icons.event_busy_outlined
                    : Icons.build_circle_outlined,
              ),
              title: Text(reminder.item.name),
              subtitle: Text(
                reminder.kind == ReminderKind.expiry
                    ? text.expiryReminder
                    : text.warrantyReminder,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openDetail(reminder.item),
            ),
          ),
      ],
    );
  }

  Widget _buildFilters(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locations = _items
        .map((item) => item.location.trim())
        .where((location) => location.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: Text(text.allItems),
            selected: _selectedCategory == null,
            onSelected: (_) => setState(() => _selectedCategory = null),
          ),
          const SizedBox(width: 8),
          ...LifeCategory.values.map(
            (category) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(text.categoryLabel(category)),
                selected: _selectedCategory == category,
                onSelected: (_) => setState(() => _selectedCategory = category),
              ),
            ),
          ),
          FilterChip(
            label: Text(text.favoritesOnly),
            selected: _showFavoritesOnly,
            onSelected: (value) => setState(() => _showFavoritesOnly = value),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(text.showArchived),
            selected: _showArchived,
            onSelected: (value) => setState(() => _showArchived = value),
          ),
          const SizedBox(width: 8),
          ...locations.map(
            (location) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(location),
                selected: _selectedLocation == location,
                onSelected: (value) => setState(
                  () => _selectedLocation = value ? location : null,
                ),
              ),
            ),
          ),
          DropdownButton<ItemSortMode>(
            value: _sortMode,
            underline: const SizedBox.shrink(),
            items: ItemSortMode.values
                .map(
                  (mode) => DropdownMenuItem(
                    value: mode,
                    child: Text(text.sortLabel(mode.name)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _sortMode = value ?? _sortMode),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final text = AppLocalizations.of(context);
    final hasFilter = _query.isNotEmpty || _selectedCategory != null;
    return Card(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              hasFilter ? text.noSearchResult : text.emptyTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (!hasFilter) ...[
              const SizedBox(height: 8),
              Text(text.emptySubtitle, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _openEditor,
                icon: const Icon(Icons.add),
                label: Text(text.addItem),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, LifeItem item) {
    final text = AppLocalizations.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _itemImage(context, item, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${text.categoryLabel(item.category)}  ${item.brand.isEmpty ? text.noImage : item.brand}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemImage(
    BuildContext context,
    LifeItem item, {
    required double size,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    Widget placeholder() => Icon(
      Icons.inventory_2_outlined,
      color: colorScheme.primary,
      size: size * 0.45,
    );
    final legacy = item.imageBase64;
    final content = item.imagePaths.isNotEmpty
        ? FutureBuilder<String?>(
            future: imageAssetStore.absolutePath(item.imagePaths.first),
            builder: (context, snapshot) {
              final path = snapshot.data;
              final provider = path == null ? null : imageProviderForPath(path);
              return provider == null
                  ? placeholder()
                  : Image(image: provider, fit: BoxFit.cover);
            },
          )
        : legacy.isEmpty
        ? placeholder()
        : Image.memory(base64Decode(legacy), fit: BoxFit.cover);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: content),
    );
  }

  IconData _categoryIcon(LifeCategory category) => switch (category) {
    LifeCategory.clothing => Icons.checkroom_outlined,
    LifeCategory.food => Icons.restaurant_outlined,
    LifeCategory.housing => Icons.home_work_outlined,
    LifeCategory.travel => Icons.directions_car_outlined,
  };
}
