import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/image_asset_store.dart';
import '../services/image_picker_service.dart';

class ItemBulkAddPage extends StatefulWidget {
  const ItemBulkAddPage({super.key});

  @override
  State<ItemBulkAddPage> createState() => _ItemBulkAddPageState();
}

class _ItemBulkAddPageState extends State<ItemBulkAddPage> {
  final List<PickedImage> _images = [];
  LifeCategory? _category;
  bool _saving = false;

  Future<void> _pickImages() async {
    final text = AppLocalizations.of(context);
    try {
      final images = await ImagePickerService.pickImages();
      if (!mounted || images.isEmpty) return;
      setState(() => _images.addAll(images));
    } on Object {
      if (mounted) _showMessage(text.imageFailed);
    }
  }

  void _removeImage(int index) {
    setState(() => _images.removeAt(index));
  }

  Future<void> _save() async {
    final category = _category;
    if (_saving || _images.isEmpty || category == null) return;

    setState(() => _saving = true);
    final batchId = DateTime.now().microsecondsSinceEpoch;
    final storedPaths = <String>[];
    final items = <LifeItem>[];
    try {
      for (var index = 0; index < _images.length; index++) {
        final image = _images[index];
        final id = '$batchId-$index';
        final now = DateTime.now();
        final path = await imageAssetStore.saveBytes(
          itemId: id,
          bytes: image.bytes,
          originalName: image.name,
          role: 'image',
        );
        storedPaths.add(path);
        items.add(
          LifeItem(
            id: id,
            name: '',
            category: category,
            imagePaths: [path],
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    } on Object {
      try {
        await imageAssetStore.deletePaths(storedPaths);
      } on Object {
        // Keep the original save error visible even if cleanup also fails.
      }
      if (mounted) {
        setState(() => _saving = false);
        _showMessage(AppLocalizations.of(context).batchSaveFailed);
      }
      return;
    }

    if (!mounted) {
      try {
        await imageAssetStore.deletePaths(storedPaths);
      } on Object {
        // The route is gone, so no records can be returned to the caller.
      }
      return;
    }
    Navigator.of(context).pop<List<LifeItem>>(items);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(text.batchAdd)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            DropdownButtonFormField<LifeCategory>(
              initialValue: _category,
              decoration: InputDecoration(
                labelText: text.category,
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: LifeCategory.values
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(text.categoryLabel(category)),
                    ),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    text.selectedImageCount(_images.length),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickImages,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(text.addImage),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_images.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 36,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      Text(text.noImagesSelected),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 128,
                  mainAxisExtent: 120,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _images.length,
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(_images[index].bytes, fit: BoxFit.cover),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: IconButton.filledTonal(
                          tooltip: text.removeImage,
                          onPressed: _saving ? null : () => _removeImage(index),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _saving || _images.isEmpty || _category == null
                  ? null
                  : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: Text(text.addItems(_images.length)),
            ),
          ],
        ),
      ),
    );
  }
}
