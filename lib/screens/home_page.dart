import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/item_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/image_asset_provider.dart';
import '../services/image_asset_store.dart';
import '../services/item_insights.dart';
import '../services/item_transfer_service.dart';
import 'item_detail_page.dart';
import 'item_editor_page.dart';
import 'reminder_page.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.repository, this.onLocaleChanged, super.key});

  final ItemRepository repository;
  final ValueChanged<Locale>? onLocaleChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<LifeItem> _items = [];
  LifeCategory? _selectedCategory;
  String? _selectedLocation;
  ItemSortMode _sortMode = ItemSortMode.updated;
  bool _showFavoritesOnly = false;
  bool _showArchived = false;
  String _query = '';
  bool _loading = true;
  int _currentIndex = 0;
  String? _loadError;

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
      if (didMigrate) await widget.repository.saveItems(migrated);
      if (!mounted) return;
      final usingFallback =
          widget.repository is SharedPreferencesItemRepository &&
          (widget.repository as SharedPreferencesItemRepository)
              .usingMemoryFallback;
      setState(() {
        _items = migrated;
        _loading = false;
        _loadError = usingFallback
            ? AppLocalizations.of(context).storageUnavailable
            : null;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _items = [];
        _loading = false;
        _loadError = AppLocalizations.of(context).storageUnavailable;
      });
    }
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
    if (!mounted) return;
    setState(() => _items = next);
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
      if (!mounted) return;
      setState(() => _items = next);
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
    if (!mounted) return;
    setState(() => _items = next);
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
    2 => ReminderPage(items: _items, onOpenItem: _openDetail),
    _ => _buildSettingsTab(context),
  };

  Widget _buildOverviewTab(BuildContext context) {
    final text = AppLocalizations.of(context);
    final recentItems = _items.take(3).toList();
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
