import 'package:flutter/material.dart';

import '../l10n/vehicle_localizations.dart';
import '../models/vehicle.dart';
import '../services/image_asset_store.dart';
import '../services/image_picker_service.dart';
import 'vehicle_support.dart';

class VehicleEditorPage extends StatefulWidget {
  const VehicleEditorPage({this.vehicle, this.labels, super.key});

  final Vehicle? vehicle;
  final VehicleLabels? labels;

  @override
  State<VehicleEditorPage> createState() => _VehicleEditorPageState();
}

class _VehicleEditorPageState extends State<VehicleEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _make;
  late final TextEditingController _model;
  late final TextEditingController _plate;
  late final TextEditingController _vin;
  late final TextEditingController _odometer;
  late final TextEditingController _notes;
  late final String _draftId;
  late String _energyType;
  late List<String> _imagePaths;
  DateTime? _purchaseDate;
  DateTime? _insuranceDate;
  DateTime? _inspectionDate;

  VehicleLabels get _text => widget.labels ?? VehicleLabels.fromContext(context);

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _draftId = vehicle?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    _name = TextEditingController(text: vehicle?.name ?? '');
    _make = TextEditingController(text: vehicle?.make ?? '');
    _model = TextEditingController(text: vehicle?.model ?? '');
    _plate = TextEditingController(text: vehicle?.plate ?? '');
    _vin = TextEditingController(text: vehicle?.vin ?? '');
    _odometer = TextEditingController(text: vehicle?.odometer?.toString() ?? '');
    _notes = TextEditingController(text: vehicle?.notes ?? '');
    _energyType = vehicle?.energyType ?? 'fuel';
    _imagePaths = [...?vehicle?.imagePaths];
    _purchaseDate = vehicle?.purchaseDate;
    _insuranceDate = vehicle?.insuranceDate;
    _inspectionDate = vehicle?.inspectionDate;
  }

  @override
  void dispose() {
    for (final controller in [_name, _make, _model, _plate, _vin, _odometer, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(String field) async {
    final current = switch (field) {
      'purchase' => _purchaseDate,
      'insurance' => _insuranceDate,
      _ => _inspectionDate,
    };
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime(2200),
      initialDate: current ?? DateTime.now(),
    );
    if (date == null || !mounted) return;
    setState(() {
      switch (field) {
        case 'purchase':
          _purchaseDate = date;
        case 'insurance':
          _insuranceDate = date;
        default:
          _inspectionDate = date;
      }
    });
  }

  Future<void> _pickPhotos() async {
    try {
      final files = await ImagePickerService.pickImages();
      if (files.isEmpty) return;
      final paths = <String>[];
      for (final file in files) {
        paths.add(await imageAssetStore.saveBytes(
          itemId: _draftId,
          bytes: file.bytes,
          originalName: file.name,
          role: 'vehicle',
        ));
      }
      if (mounted) setState(() => _imagePaths = [..._imagePaths, ...paths]);
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_text.photoFailed)));
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final odometer = parseVehicleNumber(_odometer.text);
    if (_odometer.text.trim().isNotEmpty && odometer == null) return;
    final current = widget.vehicle;
    final vehicle = current == null
        ? Vehicle(
            id: _draftId,
            name: _name.text.trim(),
            make: _make.text.trim(),
            model: _model.text.trim(),
            plate: _plate.text.trim(),
            vin: _vin.text.trim(),
            odometer: odometer,
            energyType: _energyType,
            purchaseDate: _purchaseDate,
            insuranceDate: _insuranceDate,
            inspectionDate: _inspectionDate,
            notes: _notes.text.trim(),
            imagePaths: _imagePaths,
          )
        : vehicleCopyWith(
            current,
            name: _name.text.trim(),
            make: _make.text.trim(),
            model: _model.text.trim(),
            plate: _plate.text.trim(),
            vin: _vin.text.trim(),
            odometer: odometer,
            energyType: _energyType,
            purchaseDate: _purchaseDate,
            insuranceDate: _insuranceDate,
            inspectionDate: _inspectionDate,
            notes: _notes.text.trim(),
            imagePaths: _imagePaths,
          );
    Navigator.of(context).pop(vehicle);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.vehicle == null ? _text.addVehicle : _text.editVehicle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _field(_name, _text.name, required: true, validator: (value) => value!.trim().isEmpty ? _text.requiredName : null),
            _field(_make, _text.make),
            _field(_model, _text.model),
            _field(_plate, _text.plate),
            _field(_vin, _text.vin),
            _field(_odometer, _text.odometer, keyboard: TextInputType.number),
            DropdownButtonFormField<String>(
              initialValue: _energyType,
              decoration: InputDecoration(labelText: _text.energyType),
              items: [
                DropdownMenuItem(value: 'fuel', child: Text(_text.fuel)),
                DropdownMenuItem(value: 'hybrid', child: Text(_text.hybrid)),
                DropdownMenuItem(value: 'electric', child: Text(_text.electric)),
                DropdownMenuItem(value: 'other', child: Text(_text.other)),
              ],
              onChanged: (value) => setState(() => _energyType = value ?? 'fuel'),
            ),
            const SizedBox(height: 8),
            _dateField(_text.purchaseDate, _purchaseDate, () => _pickDate('purchase')),
            _dateField(_text.insuranceDate, _insuranceDate, () => _pickDate('insurance')),
            _dateField(_text.inspectionDate, _inspectionDate, () => _pickDate('inspection')),
            _field(_notes, _text.notes, maxLines: 4),
            const SizedBox(height: 16),
            _PhotoPicker(labels: _text, paths: _imagePaths, onAdd: _pickPhotos, onRemove: (path) => setState(() => _imagePaths.remove(path))),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: Text(_text.save)),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, {bool required = false, TextInputType? keyboard, int maxLines = 1, String? Function(String?)? validator}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLines: maxLines,
          validator: required ? validator : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          readOnly: true,
          initialValue: value == null ? '' : _text.formatDate(value),
          onTap: onTap,
          decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)),
        ),
      );
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.labels, required this.paths, required this.onAdd, required this.onRemove});

  final VehicleLabels labels;
  final List<String> paths;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Text(labels.photos, style: Theme.of(context).textTheme.titleMedium), const Spacer(), Text(labels.photosCount(paths.length))]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final path in paths) InputChip(label: Text(path.split('/').last), onDeleted: () => onRemove(path)),
              ActionChip(avatar: const Icon(Icons.add_photo_alternate_outlined, size: 18), label: Text(labels.addPhotos), onPressed: onAdd),
            ]),
          ]),
        ),
      );
}
