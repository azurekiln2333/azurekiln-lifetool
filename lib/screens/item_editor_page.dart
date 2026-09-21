import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';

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
  late final TextEditingController _notesController;
  late final Map<String, TextEditingController> _detailControllers;
  late final Map<String, DateTime?> _detailDates;
  LifeCategory _category = LifeCategory.clothing;
  DateTime? _purchaseDate;
  String _imageBase64 = '';
  String _imageMimeType = '';

  static const _dateDetailKeys = {
    'productionDate',
    'expiryDate',
    'warrantyDate',
    'documentExpiry',
  };

  @override
  void initState() {
    super.initState();
    final item = widget.item;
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
    _notesController = TextEditingController(text: item?.notes ?? '');
    _purchaseDate = item?.purchaseDate;
    _imageBase64 = item?.imageBase64 ?? '';
    _imageMimeType = item?.imageMimeType ?? '';
    _detailControllers = {
      for (final key
          in categoryDetailKeys.values.expand((keys) => keys).toSet())
        key: TextEditingController(
          text: _initialDetailText(key, item?.details[key] ?? ''),
        ),
    };
    _detailDates = {
      for (final key in _dateDetailKeys)
        key: DateTime.tryParse(item?.details[key] ?? ''),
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
    _notesController.dispose();
    for (final controller in _detailControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final text = AppLocalizations.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null) return;
      final file = result.files.single;
      if (file.bytes == null) {
        _showMessage(text.imageFailed);
        return;
      }
      setState(() {
        _imageBase64 = base64Encode(file.bytes!);
        _imageMimeType = _mimeType(file.extension);
      });
    } on Object {
      if (mounted) _showMessage(text.imageFailed);
    }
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
      appBar: AppBar(title: Text(isEditing ? text.edit : text.addItem)),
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
              validator: (value) => value == null || value.trim().isEmpty
                  ? text.requiredName
                  : null,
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
            _textField(_notesController, text.notes, maxLines: 4),
            const SizedBox(height: 28),
            Text(
              text.categoryInformation,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ..._buildCategoryFields(context),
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
    final hasImage = _imageBase64.isNotEmpty;
    return Card(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: hasImage
                  ? Image.memory(base64Decode(_imageBase64), fit: BoxFit.cover)
                  : Icon(
                      Icons.image_outlined,
                      size: 36,
                      color: Theme.of(context).colorScheme.primary,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasImage ? text.replaceImage : text.addImage,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(hasImage ? text.noImage : '支持 JPG、PNG 等常用图片格式。'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.upload_outlined),
                        label: Text(
                          hasImage ? text.replaceImage : text.addImage,
                        ),
                      ),
                      if (hasImage)
                        IconButton(
                          tooltip: text.removeImage,
                          onPressed: () => setState(() {
                            _imageBase64 = '';
                            _imageMimeType = '';
                          }),
                          icon: const Icon(Icons.delete_outline),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
          'instructions',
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
