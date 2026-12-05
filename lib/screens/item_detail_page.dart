import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/image_asset_provider.dart';
import '../services/image_asset_store.dart';
import 'media_preview_page.dart';
import 'item_editor_page.dart';

class ItemDetailResult {
  const ItemDetailResult({this.item, this.deleted = false});

  const ItemDetailResult.deleted() : item = null, deleted = true;

  final LifeItem? item;
  final bool deleted;
}

class ItemDetailPage extends StatefulWidget {
  const ItemDetailPage({required this.item, super.key});

  final LifeItem item;

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  Future<void> _edit() async {
    final item = await Navigator.of(context).push<LifeItem>(
      MaterialPageRoute(builder: (_) => ItemEditorPage(item: widget.item)),
    );
    if (item != null && mounted) {
      Navigator.pop(context, ItemDetailResult(item: item));
    }
  }

  Future<void> _delete() async {
    final text = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(text.confirmDeleteTitle),
        content: Text(text.confirmDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(text.cancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(text.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop(context, const ItemDetailResult.deleted());
    }
  }

  String _date(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final item = widget.item;
    final detailEntries = item.details.entries
        .where((entry) => entry.key != 'instructions')
        .toList();
    final instructionText = item.details['instructions'] ?? '';
    final instructionPaths = item.detailImagePaths['instructions'] ?? const <String>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(item.name.trim().isEmpty ? text.unnamedItem : item.name),
        actions: [
          IconButton(
            tooltip: text.edit,
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: text.delete,
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _buildImage(context, item),
          const SizedBox(height: 24),
          Text(
            text.commonInformation,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _buildInfoCard(context, [
            _InfoRow(text.category, text.categoryLabel(item.category)),
            if (item.location.isNotEmpty) _InfoRow(text.location, item.location),
            if (item.quantity.isNotEmpty)
              _InfoRow(
                text.quantity,
                item.unit.isEmpty ? item.quantity : '${item.quantity} ${item.unit}',
              ),
            if (item.brand.isNotEmpty) _InfoRow(text.brand, item.brand),
            if (item.purchasePlace.isNotEmpty)
              _InfoRow(text.purchasePlace, item.purchasePlace),
            if (item.purchaseDate != null)
              _InfoRow(
                text.purchaseDate,
                _date(item.purchaseDate!.toIso8601String()),
              ),
            if (item.purchasePrice != null)
              _InfoRow(
                text.purchasePrice,
                '${item.currency} ${item.purchasePrice!.toStringAsFixed(2)}',
              ),
            if (item.serialNumber.isNotEmpty)
              _InfoRow(text.serialNumber, item.serialNumber),
            if (item.barcode.isNotEmpty) _InfoRow(text.barcode, item.barcode),
            if (item.notes.isNotEmpty) _InfoRow(text.notes, item.notes),
          ]),
          if (detailEntries.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              text.categoryInformation,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _buildInfoCard(
              context,
              detailEntries
                  .map(
                    (entry) => _InfoRow(
                      text.detailLabel(entry.key),
                      _date(entry.value),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (instructionText.isNotEmpty || instructionPaths.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              text.instructions,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (instructionText.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoCard(context, [
                _InfoRow(text.instructions, _date(instructionText)),
              ]),
            ],
            if (instructionPaths.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildCarousel(context, instructionPaths),
            ],
          ],
          for (final entry in item.attachmentPaths.entries)
            if (entry.value.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                text.attachmentLabel(entry.key),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildCarousel(context, entry.value),
            ],
        ],
      ),
    );
  }

  Widget _buildImage(BuildContext context, LifeItem item) {
    if (item.imagePaths.isNotEmpty) {
      return _buildCarousel(context, item.imagePaths);
    }
    final colorScheme = Theme.of(context).colorScheme;
    if (item.imageBase64.isEmpty) {
      return _emptyImage(context, colorScheme.primaryContainer, Icons.inventory_2_outlined);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Image.memory(
        base64Decode(item.imageBase64),
        fit: BoxFit.cover,
        height: 300,
        width: double.infinity,
      ),
    );
  }

  Widget _emptyImage(BuildContext context, Color color, IconData icon) => Container(
    height: 220,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
    child: Center(child: Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary)),
  );

  Widget _buildCarousel(BuildContext context, List<String> paths) {
    final text = AppLocalizations.of(context);
    if (paths.isEmpty) {
      return _emptyImage(context, Theme.of(context).colorScheme.primaryContainer, Icons.image_outlined);
    }
    return SizedBox(
      height: 360,
      child: PageView.builder(
        itemCount: paths.length,
        itemBuilder: (context, index) {
          final path = paths[index];
          return GestureDetector(
            onTap: () => _openPreview(context, paths, index),
            child: Column(
              children: [
                Expanded(
                  child: FutureBuilder<String?>(
                    future: imageAssetStore.absolutePath(path),
                    builder: (context, snapshot) {
                      final absolutePath = snapshot.data;
                      final provider = absolutePath == null
                          ? null
                          : imageProviderForPath(absolutePath);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: provider == null
                            ? _emptyImage(context, Theme.of(context).colorScheme.errorContainer, Icons.broken_image_outlined)
                            : Image(image: provider, fit: BoxFit.contain, width: double.infinity),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                FutureBuilder<int?>(
                  future: imageAssetStore.sizeOf(path),
                  builder: (context, snapshot) => Text(
                    '${index + 1}/${paths.length}  ${text.fileSize}: ${snapshot.data == null ? '-' : text.formatFileSize(snapshot.data!)}',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openPreview(BuildContext context, List<String> paths, int initialPage) async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 160),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (_, _, _) => MediaPreviewPage(
          paths: paths,
          initialPage: initialPage,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, List<_InfoRow> rows) => Card(
    color: Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: rows.map((row) => _buildInfoRow(context, row)).toList(),
      ),
    ),
  );

  Widget _buildInfoRow(BuildContext context, _InfoRow row) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(row.label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(row.value, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    ),
  );
}

class _InfoRow {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;
}
