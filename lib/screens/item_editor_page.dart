import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/image_asset_provider.dart';
import '../services/image_asset_store.dart';
import '../services/image_picker_service.dart';
import 'item_bulk_add_page.dart';

class ItemEditorPage extends StatefulWidget {
  const ItemEditorPage({this.item, super.key});

  final LifeItem? item;

  @override
  State<ItemEditorPage> createState() => _ItemEditorPageState();
}

class _ItemEditorPageState extends State<ItemEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _brandController;
  late final TextEditingController _purchasePlaceController;
  late final TextEditingController _purchaseDateController;
  late final TextEditingController _locationController;
  late final TextEditingController _priceController;
  late final TextEditingController _currencyController;
  late final TextEditingController _serialNumberController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _tagsController;
  late final TextEditingController _notesController;
  late final Map<String, TextEditingController> _detailControllers;
  late final Map<String, DateTime?> _detailDates;
  LifeCategory _category = LifeCategory.clothing;
  DateTime? _purchaseDate;
  DateTime? _expiryDate;
  DateTime? _warrantyDate;
  bool _favorite = false;
  bool _archived = false;
  int _reminderDays = 30;
  String _imageBase64 = '';
  String _imageMimeType = '';
  late final String _draftId;
  late List<String> _imagePaths;
  late Map<String, List<String>> _detailImagePaths;
  late Map<String, List<String>> _attachmentPaths;

  static const _dateDetailKeys = {
    'productionDate',
    'expiryDate',
    'warrantyDate',
    'documentExpiry',
  };

  static const _attachmentRoles = ['receipt', 'manual', 'warranty', 'service'];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _draftId = item?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    _category = item?.category ?? LifeCategory.clothing;
    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(text: item?.quantity ?? '');
    _unitController = TextEditingController(text: item?.unit ?? '');
    _brandController = TextEditingController(text: item?.brand ?? '');
    _purchasePlaceController = TextEditingController(
      text: item?.purchasePlace ?? '',
    );
    _purchaseDateController = TextEditingController(
      text: item?.purchaseDate == null ? '' : _formatDate(item!.purchaseDate!),
    );
    _locationController = TextEditingController(text: item?.location ?? '');
    _priceController = TextEditingController(
      text: item?.purchasePrice?.toString() ?? '',
    );
    _currencyController = TextEditingController(text: item?.currency ?? 'CNY');
    _serialNumberController = TextEditingController(
      text: item?.serialNumber ?? '',
    );
    _barcodeController = TextEditingController(text: item?.barcode ?? '');
    _tagsController = TextEditingController(text: item?.tags.join(', ') ?? '');
    _notesController = TextEditingController(text: item?.notes ?? '');
    _purchaseDate = item?.purchaseDate;
    _expiryDate = item?.expiryDate ?? DateTime.tryParse(item?.details['expiryDate'] ?? '');
    _warrantyDate = item?.warrantyDate ?? DateTime.tryParse(item?.details['warrantyDate'] ?? '');
    _favorite = item?.favorite ?? false;
    _archived = item?.archived ?? false;
    _reminderDays = item?.reminderDays ?? 30;
    _imageBase64 = item?.imageBase64 ?? '';
    _imageMimeType = item?.imageMimeType ?? '';
    _imagePaths = [...?item?.imagePaths];
    _detailImagePaths = {
      for (final entry in item?.detailImagePaths.entries ?? <MapEntry<String, List<String>>>{})
        entry.key: [...entry.value],
    };
    _attachmentPaths = {
      for (final entry in item?.attachmentPaths.entries ?? <MapEntry<String, List<String>>>{})
        entry.key: [...entry.value],
    };
    _detailControllers = {
      for (final key
          in categoryDetailKeys.values.expand((keys) => keys).toSet())
        key: TextEditingController(
          text: _initialDetailText(key, item?.details[key] ?? ''),
        ),
    };
    _detailDates = {
      for (final key in _dateDetailKeys)
        key: key == 'expiryDate'
            ? _expiryDate
            : key == 'warrantyDate'
            ? _warrantyDate
            : DateTime.tryParse(item?.details[key] ?? ''),
    };
  }

  String _initialDetailText(String key, String value) {
    if (!_dateDetailKeys.contains(key)) return value;
    final date = DateTime.tryParse(value);
    return date == null ? '' : _formatDate(date);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _brandController.dispose();
    _purchasePlaceController.dispose();
    _purchaseDateController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _currencyController.dispose();
    _serialNumberController.dispose();
    _barcodeController.dispose();
    _tagsController.dispose();
    _notesController.dispose();
    for (final controller in _detailControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages({String? role, bool attachment = false}) async {
    final text = AppLocalizations.of(context);
    try {
      final files = await ImagePickerService.pickImages();
      if (files.isEmpty) return;
      final paths = <String>[];
      for (final file in files) {
        paths.add(
          await imageAssetStore.saveBytes(
            itemId: _draftId,
            bytes: file.bytes,
            originalName: file.name,
            role: role ?? 'image',
          ),
        );
      }
      setState(() {
        if (role == null) {
          _imagePaths = [..._imagePaths, ...paths];
          _imageBase64 = '';
          _imageMimeType = _mimeType(files.first.extension);
        } else if (attachment) {
          _attachmentPaths[role] = [
            ...(_attachmentPaths[role] ?? <String>[]),
            ...paths,
          ];
        } else {
          _detailImagePaths[role] = [
            ...(_detailImagePaths[role] ?? <String>[]),
            ...paths,
          ];
        }
      });
    } on Object {
      if (mounted) _showMessage(text.imageFailed);
    }
  }

  Future<void> _removeImage(
    String path, {
    String? role,
    bool attachment = false,
  }) async {
    setState(() {
      if (role == null) {
        _imagePaths = _imagePaths.where((entry) => entry != path).toList();
        if (_imagePaths.isEmpty) _imageBase64 = '';
      } else if (attachment) {
        final paths = (_attachmentPaths[role] ?? [])
            .where((entry) => entry != path)
            .toList();
        if (paths.isEmpty) {
          _attachmentPaths.remove(role);
        } else {
          _attachmentPaths[role] = paths;
        }
      } else {
        final paths = (_detailImagePaths[role] ?? [])
            .where((entry) => entry != path)
            .toList();
        if (paths.isEmpty) {
          _detailImagePaths.remove(role);
        } else {
          _detailImagePaths[role] = paths;
        }
      }
    });
    await imageAssetStore.deletePaths([path]);
  }

  void _moveImage(
    int index,
    int delta, {
    String? role,
    bool attachment = false,
  }) {
    final paths = role == null
        ? _imagePaths
        : attachment
        ? (_attachmentPaths[role] ?? [])
        : (_detailImagePaths[role] ?? []);
    final target = index + delta;
    if (target < 0 || target >= paths.length) return;
    setState(() {
      final next = [...paths];
      final value = next.removeAt(index);
      next.insert(target, value);
      if (role == null) {
        _imagePaths = next;
      } else if (attachment) {
        _attachmentPaths[role] = next;
      } else {
        _detailImagePaths[role] = next;
      }
    });
  }

  String _mimeType(String? extension) => switch (extension?.toLowerCase()) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  Future<void> _pickPurchaseDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1950),
      lastDate: DateTime(2200),
      initialDate: _purchaseDate ?? DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _purchaseDate = date;
        _purchaseDateController.text = _formatDate(date);
      });
    }
  }

  Future<void> _pickDetailDate(String key) async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1950),
      lastDate: DateTime(2200),
      initialDate: _detailDates[key] ?? DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _detailDates[key] = date;
        _detailControllers[key]!.text = _formatDate(date);
      });
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _openBulkAdd() async {
    final items = await Navigator.of(context).push<List<LifeItem>>(
      MaterialPageRoute(builder: (_) => const ItemBulkAddPage()),
    );
    if (items != null && mounted) {
      Navigator.of(context).pop<List<LifeItem>>(items);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final details = <String, String>{};
    for (final key in categoryDetailKeys[_category]!) {
      final date = _detailDates[key];
      final value = date == null
          ? _detailControllers[key]!.text.trim()
          : date.toIso8601String();
      if (value.isNotEmpty) details[key] = value;
    }
    final item = LifeItem(
      id: widget.item?.id ?? now.microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      category: _category,
      quantity: _quantityController.text.trim(),
      unit: _unitController.text.trim(),
      brand: _brandController.text.trim(),
      purchasePlace: _purchasePlaceController.text.trim(),
      purchaseDate: _purchaseDate,
      notes: _notesController.text.trim(),
      imageBase64: _imageBase64,
      imageMimeType: _imageMimeType,
      imagePaths: _imagePaths,
      detailImagePaths: _detailImagePaths,
      attachmentPaths: _attachmentPaths,
      favorite: _favorite,
      archived: _archived,
      tags: _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toSet()
          .toList(),
      location: _locationController.text.trim(),
      purchasePrice: double.tryParse(_priceController.text.trim()),
      currency: _currencyController.text.trim().isEmpty
          ? 'CNY'
          : _currencyController.text.trim().toUpperCase(),
      serialNumber: _serialNumberController.text.trim(),
      barcode: _barcodeController.text.trim(),
      expiryDate: _detailDates['expiryDate'] ?? _expiryDate,
      warrantyDate: _detailDates['warrantyDate'] ?? _warrantyDate,
      reminderDays: _reminderDays,
      details: details,
      createdAt: widget.item?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.of(context).pop(item);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final isEditing = widget.item != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? text.edit : text.addItem),
        actions: [
          if (!isEditing)
            IconButton(
              tooltip: text.batchAdd,
              onPressed: _openBulkAdd,
              icon: const Icon(Icons.library_add_outlined),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _buildImagePicker(context),
            const SizedBox(height: 24),
            Text(
              text.commonInformation,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              autofocus: !isEditing,
              decoration: InputDecoration(
                labelText: text.name,
                prefixIcon: const Icon(Icons.label_outline),
              ),
              validator: (value) {
                if (value != null && value.trim().isNotEmpty) return null;
                if (widget.item?.name.trim().isEmpty ?? false) return null;
                return text.requiredName;
              },
            ),
            const SizedBox(height: 12),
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
              onChanged: (value) =>
                  setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _textField(_quantityController, text.quantity)),
                const SizedBox(width: 12),
                Expanded(child: _textField(_unitController, text.unit)),
              ],
            ),
            const SizedBox(height: 12),
            _textField(_brandController, text.brand),
            const SizedBox(height: 12),
            _textField(_purchasePlaceController, text.purchasePlace),
            const SizedBox(height: 12),
            _dateField(
              controller: _purchaseDateController,
              label: text.purchaseDate,
              onTap: _pickPurchaseDate,
            ),
            const SizedBox(height: 12),
            _textField(_locationController, text.location),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _textField(_priceController, text.purchasePrice)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 96,
                  child: _textField(_currencyController, text.currency),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _textField(_serialNumberController, text.serialNumber),
            const SizedBox(height: 12),
            _textField(_barcodeController, text.barcode),
            const SizedBox(height: 12),
            _textField(_tagsController, text.tagsHint),
            const SizedBox(height: 4),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(text.favorite),
              value: _favorite,
              onChanged: (value) => setState(() => _favorite = value),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(text.archived),
              value: _archived,
              onChanged: (value) => setState(() => _archived = value),
            ),
            DropdownButtonFormField<int>(
              initialValue: _reminderDays,
              decoration: InputDecoration(
                labelText: text.reminderWindow,
                prefixIcon: const Icon(Icons.notifications_none_outlined),
              ),
              items: [7, 14, 30, 60, 90]
                  .map(
                    (days) => DropdownMenuItem(
                      value: days,
                      child: Text(text.daysBefore(days)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(
                () => _reminderDays = value ?? _reminderDays,
              ),
            ),
            const SizedBox(height: 12),
            _textField(_notesController, text.notes, maxLines: 4),
            const SizedBox(height: 28),
            Text(
              text.categoryInformation,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ..._buildCategoryFields(context),
            const SizedBox(height: 28),
            ..._buildAttachmentFields(context),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(text.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker(BuildContext context) {
    final text = AppLocalizations.of(context);
    final hasImage = _imageBase64.isNotEmpty || _imagePaths.isNotEmpty;
    return Card(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasImage ? text.replaceImage : text.addImage,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _buildMediaStrip(context, _imagePaths, role: null),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _pickImages(),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(text.addImage),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaStrip(
    BuildContext context,
    List<String> paths, {
    required String? role,
    bool attachment = false,
  }) {
    final text = AppLocalizations.of(context);
    if (paths.isEmpty && role == null && _imageBase64.isNotEmpty) {
      return SizedBox(
        height: 92,
        width: 92,
        child: Image.memory(base64Decode(_imageBase64), fit: BoxFit.cover),
      );
    }
    if (paths.isEmpty) {
      return Text(text.noImage, style: Theme.of(context).textTheme.bodyMedium);
    }
    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final path = paths[index];
          return SizedBox(
            width: 116,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: _storedImage(path)),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          tooltip: text.removeImage,
                          onPressed: () => _removeImage(
                            path,
                            role: role,
                            attachment: attachment,
                          ),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: text.moveImageLeft,
                      onPressed: index == 0
                          ? null
                          : () => _moveImage(
                              index,
                              -1,
                              role: role,
                              attachment: attachment,
                            ),
                      icon: const Icon(Icons.chevron_left, size: 18),
                    ),
                    Text('${index + 1}'),
                    IconButton(
                      tooltip: text.moveImageRight,
                      onPressed: index == paths.length - 1
                          ? null
                          : () => _moveImage(
                              index,
                              1,
                              role: role,
                              attachment: attachment,
                            ),
                      icon: const Icon(Icons.chevron_right, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _storedImage(String path) => FutureBuilder<String?>(
    future: imageAssetStore.absolutePath(path),
    builder: (context, snapshot) {
      final absolutePath = snapshot.data;
      final provider = absolutePath == null
          ? null
          : imageProviderForPath(absolutePath);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: provider == null
              ? const Center(child: Icon(Icons.broken_image_outlined))
              : Image(image: provider, fit: BoxFit.cover),
        ),
      );
    },
  );

  List<Widget> _buildAttachmentFields(BuildContext context) {
    final text = AppLocalizations.of(context);
    return [
      Text(
        text.attachments,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      for (final role in _attachmentRoles) ...[
        Text(text.attachmentLabel(role)),
        const SizedBox(height: 8),
        _buildMediaStrip(
          context,
          _attachmentPaths[role] ?? const [],
          role: role,
          attachment: true,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _pickImages(role: role, attachment: true),
          icon: const Icon(Icons.attach_file_outlined),
          label: Text(text.addAttachment),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  List<Widget> _buildCategoryFields(BuildContext context) {
    final text = AppLocalizations.of(context);
    final keys = categoryDetailKeys[_category]!;
    return [
      if (_category == LifeCategory.food) ...[
        DropdownButtonFormField<String>(
          initialValue: _detailControllers['kind']!.text.isEmpty
              ? 'food'
              : _detailControllers['kind']!.text,
          decoration: InputDecoration(
            labelText: text.itemType,
            prefixIcon: const Icon(Icons.medical_services_outlined),
          ),
          items: [
            DropdownMenuItem(value: 'food', child: Text(text.foodItem)),
            DropdownMenuItem(value: 'medicine', child: Text(text.medicine)),
          ],
          onChanged: (value) => setState(
            () => _detailControllers['kind']!.text = value ?? 'food',
          ),
        ),
        const SizedBox(height: 12),
      ],
      ...keys.where((key) => key != 'kind').map((key) {
        final isDate = _dateDetailKeys.contains(key);
        final medicineOnly = {
          'specification',
          'dosage',
          'contraindications',
        }.contains(key);
        final isMedicine = _detailControllers['kind']?.text == 'medicine';
        if (medicineOnly && !isMedicine) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: isDate
              ? _dateField(
                  controller: _detailControllers[key]!,
                  label: text.detailLabel(key),
                  onTap: () => _pickDetailDate(key),
                )
              : _textField(
                  _detailControllers[key]!,
                  text.detailLabel(key),
                  maxLines: key == 'instructions' || key == 'contraindications'
                      ? 4
                      : 1,
                ),
        );
      }),
      if (_category == LifeCategory.food) ...[
        const SizedBox(height: 4),
        Text(
          text.addInstructionImage,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _buildMediaStrip(
          context,
          _detailImagePaths['instructions'] ?? const [],
          role: 'instructions',
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _pickImages(role: 'instructions'),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(text.addInstructionImage),
        ),
      ],
    ];
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    decoration: InputDecoration(labelText: label),
  );

  Widget _dateField({
    required TextEditingController controller,
    required String label,
    required VoidCallback onTap,
  }) => TextFormField(
    controller: controller,
    readOnly: true,
    onTap: onTap,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.calendar_today_outlined),
    ),
  );
}
