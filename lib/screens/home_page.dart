import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/item_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/item_transfer_service.dart';
import 'item_detail_page.dart';
import 'item_editor_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.repository, super.key});

  final ItemRepository repository;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<LifeItem> _items = [];
  LifeCategory? _selectedCategory;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final items = await widget.repository.loadItems();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  List<LifeItem> get _filteredItems {
    final query = _query.trim().toLowerCase();
    return _items.where((item) {
      final matchesCategory =
          _selectedCategory == null || item.category == _selectedCategory;
      final searchable = '${item.name} ${item.brand} ${item.notes}'
          .toLowerCase();
      return matchesCategory && (query.isEmpty || searchable.contains(query));
    }).toList();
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
      final path = await ItemTransferService.saveBackup(
        ItemTransferService.encode(_items),
      );
      if (path != null && mounted) _showMessage(text.exported);
    } on Object {
      if (mounted) _showMessage(text.operationFailed);
    }
  }

  Future<void> _importItems() async {
    final text = AppLocalizations.of(context);
    try {
      final file = await ItemTransferService.pickBackup();
      final bytes = file?.bytes;
      if (bytes == null) return;
      final imported = ItemTransferService.decode(bytes);
      if (!mounted) return;
      final shouldImport = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(text.importPreviewTitle),
          content: Text(
            text.importPreviewBody.replaceFirst(
              '{count}',
              '${imported.length}',
            ),
          ),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(text.homeTitle),
        actions: [
          PopupMenuButton<_HomeAction>(
            tooltip: '数据操作',
            onSelected: (action) =>
                action == _HomeAction.import ? _importItems() : _exportItems(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _HomeAction.import,
                child: Text(text.importAction),
              ),
              PopupMenuItem(
                value: _HomeAction.export,
                child: Text(text.exportAction),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        icon: const Icon(Icons.add),
        label: Text(text.addItem),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadItems,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
                children: [
                  Text(
                    text.overviewSubtitle,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  _buildCategoryGrid(context),
                  const SizedBox(height: 28),
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: text.searchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: '清除搜索',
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
                        '$count 件',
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

  Widget _buildFilters(BuildContext context) {
    final text = AppLocalizations.of(context);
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
    Widget content;
    if (item.imageBase64.isEmpty) {
      content = Icon(
        Icons.inventory_2_outlined,
        color: colorScheme.primary,
        size: size * 0.45,
      );
    } else {
      try {
        content = Image.memory(
          base64Decode(item.imageBase64),
          fit: BoxFit.cover,
          width: size,
          height: size,
        );
      } on Object {
        content = Icon(
          Icons.broken_image_outlined,
          color: colorScheme.error,
          size: size * 0.45,
        );
      }
    }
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

enum _HomeAction { import, export }
