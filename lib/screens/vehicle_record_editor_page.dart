import 'package:flutter/material.dart';

import '../l10n/vehicle_localizations.dart';
import '../models/vehicle.dart';
import '../services/image_asset_store.dart';
import '../services/image_picker_service.dart';
import 'vehicle_support.dart';

enum VehicleRecordKind {
  fuel,
  charging,
  maintenance,
  parking,
  expense,
  document,
}

class VehicleFuelEditorPage extends StatelessWidget {
  const VehicleFuelEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleFuelEntry? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.fuel,
        record: entry,
        labels: labels,
      );
}

class VehicleChargingEditorPage extends StatelessWidget {
  const VehicleChargingEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleChargeEntry? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.charging,
        record: entry,
        labels: labels,
      );
}

class VehicleMaintenanceEditorPage extends StatelessWidget {
  const VehicleMaintenanceEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleMaintenanceEntry? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.maintenance,
        record: entry,
        labels: labels,
      );
}

class VehicleParkingEditorPage extends StatelessWidget {
  const VehicleParkingEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleParkingEntry? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.parking,
        record: entry,
        labels: labels,
      );
}

class VehicleExpenseEditorPage extends StatelessWidget {
  const VehicleExpenseEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleExpenseEntry? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.expense,
        record: entry,
        labels: labels,
      );
}

class VehicleDocumentEditorPage extends StatelessWidget {
  const VehicleDocumentEditorPage({required this.vehicleId, this.entry, this.initialKind, this.labels, super.key});
  final String vehicleId;
  final VehicleDocument? entry;
  final String? initialKind;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleRecordEditorPage(
        vehicleId: vehicleId,
        kind: VehicleRecordKind.document,
        record: entry,
        initialDocumentKind: initialKind,
        labels: labels,
      );
}

class VehicleInsuranceEditorPage extends StatelessWidget {
  const VehicleInsuranceEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleDocument? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleDocumentEditorPage(
        vehicleId: vehicleId,
        entry: entry,
        initialKind: 'insurance',
        labels: labels,
      );
}

class VehicleInspectionEditorPage extends StatelessWidget {
  const VehicleInspectionEditorPage({required this.vehicleId, this.entry, this.labels, super.key});
  final String vehicleId;
  final VehicleDocument? entry;
  final VehicleLabels? labels;
  @override
  Widget build(BuildContext context) => VehicleDocumentEditorPage(
        vehicleId: vehicleId,
        entry: entry,
        initialKind: 'inspection',
        labels: labels,
      );
}

class VehicleRecordEditorPage extends StatefulWidget {
  const VehicleRecordEditorPage({
    required this.vehicleId,
    required this.kind,
    this.record,
    this.initialDocumentKind,
    this.labels,
    super.key,
  });

  final String vehicleId;
  final VehicleRecordKind kind;
  final Object? record;
  final String? initialDocumentKind;
  final VehicleLabels? labels;

  @override
  State<VehicleRecordEditorPage> createState() => _VehicleRecordEditorPageState();
}

class _VehicleRecordEditorPageState extends State<VehicleRecordEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _odometer;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _amount;
  late final TextEditingController _currency;
  late final TextEditingController _station;
  late final TextEditingController _provider;
  late final TextEditingController _duration;
  late final TextEditingController _energy;
  late final TextEditingController _location;
  late final TextEditingController _category;
  late final TextEditingController _nextOdometer;
  late final TextEditingController _notes;
  late final String _draftId;
  late DateTime _date;
  DateTime? _nextDueDate;
  DateTime? _endAt;
  DateTime? _expiryDate;
  late String _documentKind;
  late List<String> _imagePaths;

  VehicleLabels get _text => widget.labels ?? VehicleLabels.fromContext(context);
  bool get _isDocument => widget.kind == VehicleRecordKind.document;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _draftId = (record as dynamic)?.id as String? ?? DateTime.now().microsecondsSinceEpoch.toString();
    _title = TextEditingController();
    _odometer = TextEditingController();
    _quantity = TextEditingController();
    _unit = TextEditingController(text: widget.kind == VehicleRecordKind.charging ? 'kWh' : 'L');
    _amount = TextEditingController();
    _currency = TextEditingController(text: 'CNY');
    _station = TextEditingController();
    _provider = TextEditingController();
    _duration = TextEditingController();
    _energy = TextEditingController();
    _location = TextEditingController();
    _category = TextEditingController(text: 'other');
    _nextOdometer = TextEditingController();
    _notes = TextEditingController();
    _date = DateTime.now();
    _documentKind = widget.initialDocumentKind ?? 'other';
    _imagePaths = [];
    _loadRecord(record);
  }

  void _loadRecord(Object? record) {
    switch (widget.kind) {
      case VehicleRecordKind.fuel:
        final value = record as VehicleFuelEntry?;
        if (value == null) return;
        _date = value.date;
        _odometer.text = value.odometerKm?.toString() ?? '';
        _quantity.text = value.quantity?.toString() ?? '';
        _unit.text = value.unit;
        _amount.text = value.amount?.toString() ?? '';
        _currency.text = value.currency;
        _station.text = value.station;
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
      case VehicleRecordKind.charging:
        final value = record as VehicleChargeEntry?;
        if (value == null) return;
        _date = value.date;
        _odometer.text = value.odometerKm?.toString() ?? '';
        _energy.text = value.energyKwh?.toString() ?? '';
        _amount.text = value.amount?.toString() ?? '';
        _currency.text = value.currency;
        _provider.text = value.provider;
        _duration.text = value.durationMinutes?.toString() ?? '';
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
      case VehicleRecordKind.maintenance:
        final value = record as VehicleMaintenanceEntry?;
        if (value == null) return;
        _title.text = value.title;
        _date = value.date;
        _odometer.text = value.odometerKm?.toString() ?? '';
        _nextDueDate = value.nextDueDate;
        _nextOdometer.text = value.nextDueOdometerKm?.toString() ?? '';
        _amount.text = value.amount?.toString() ?? '';
        _currency.text = value.currency;
        _provider.text = value.provider;
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
      case VehicleRecordKind.parking:
        final value = record as VehicleParkingEntry?;
        if (value == null) return;
        _date = value.startAt;
        _endAt = value.endAt;
        _location.text = value.location;
        _amount.text = value.amount?.toString() ?? '';
        _currency.text = value.currency;
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
      case VehicleRecordKind.expense:
        final value = record as VehicleExpenseEntry?;
        if (value == null) return;
        _date = value.date;
        _category.text = value.category;
        _amount.text = value.amount.toString();
        _currency.text = value.currency;
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
      case VehicleRecordKind.document:
        final value = record as VehicleDocument?;
        if (value == null) return;
        _documentKind = value.kind;
        _expiryDate = value.expiryDate;
        _notes.text = value.notes;
        _imagePaths = [...value.imagePaths];
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _title, _odometer, _quantity, _unit, _amount, _currency, _station,
      _provider, _duration, _energy, _location, _category, _nextOdometer, _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _pageTitle => switch (widget.kind) {
        VehicleRecordKind.fuel => _text.addFuel,
        VehicleRecordKind.charging => _text.addCharging,
        VehicleRecordKind.maintenance => _text.addMaintenance,
        VehicleRecordKind.parking => _text.addParking,
        VehicleRecordKind.expense => _text.addExpense,
        VehicleRecordKind.document => _text.addDocument,
      };

  Future<void> _pickDate({required bool expiry, bool end = false, bool next = false}) async {
    final current = expiry ? _expiryDate : end ? _endAt : next ? _nextDueDate : _date;
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime(2200),
      initialDate: current ?? DateTime.now(),
    );
    if (value == null || !mounted) return;
    setState(() {
      if (expiry) {
        _expiryDate = value;
      } else if (end) {
        _endAt = value;
      } else if (next) {
        _nextDueDate = value;
      } else {
        _date = value;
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
          role: 'vehicle-${widget.kind.name}',
        ));
      }
      if (mounted) setState(() => _imagePaths = [..._imagePaths, ...paths]);
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_text.photoFailed)));
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = parseVehicleNumber(_amount.text);
    if (widget.kind == VehicleRecordKind.expense && amount == null) return;
    final record = switch (widget.kind) {
      VehicleRecordKind.fuel => VehicleFuelEntry(
          id: _draftId, vehicleId: widget.vehicleId, date: _date,
          odometerKm: parseVehicleNumber(_odometer.text), quantity: parseVehicleNumber(_quantity.text), unit: _unit.text.trim().isEmpty ? 'L' : _unit.text.trim(), amount: amount, currency: _currency.text.trim().isEmpty ? 'CNY' : _currency.text.trim(), station: _station.text.trim(), notes: _notes.text.trim(), imagePaths: _imagePaths),
      VehicleRecordKind.charging => VehicleChargeEntry(
          id: _draftId, vehicleId: widget.vehicleId, date: _date,
          odometerKm: parseVehicleNumber(_odometer.text), energyKwh: parseVehicleNumber(_energy.text), amount: amount, currency: _currency.text.trim().isEmpty ? 'CNY' : _currency.text.trim(), provider: _provider.text.trim(), durationMinutes: parseVehicleInteger(_duration.text), notes: _notes.text.trim(), imagePaths: _imagePaths),
      VehicleRecordKind.maintenance => VehicleMaintenanceEntry(
          id: _draftId, vehicleId: widget.vehicleId, title: _title.text.trim(), date: _date,
          odometerKm: parseVehicleNumber(_odometer.text), nextDueDate: _nextDueDate, nextDueOdometerKm: parseVehicleNumber(_nextOdometer.text), amount: amount, currency: _currency.text.trim().isEmpty ? 'CNY' : _currency.text.trim(), provider: _provider.text.trim(), notes: _notes.text.trim(), imagePaths: _imagePaths),
      VehicleRecordKind.parking => VehicleParkingEntry(
          id: _draftId, vehicleId: widget.vehicleId, startAt: _date, endAt: _endAt,
          location: _location.text.trim(), amount: amount, currency: _currency.text.trim().isEmpty ? 'CNY' : _currency.text.trim(), notes: _notes.text.trim(), imagePaths: _imagePaths),
      VehicleRecordKind.expense => VehicleExpenseEntry(
          id: _draftId, vehicleId: widget.vehicleId, date: _date, category: _category.text.trim().isEmpty ? 'other' : _category.text.trim(), amount: amount!, currency: _currency.text.trim().isEmpty ? 'CNY' : _currency.text.trim(), notes: _notes.text.trim(), imagePaths: _imagePaths),
      VehicleRecordKind.document => VehicleDocument(
          id: _draftId, vehicleId: widget.vehicleId, kind: _documentKind, expiryDate: _expiryDate, notes: _notes.text.trim(), imagePaths: _imagePaths),
    };
    Navigator.of(context).pop(record);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_pageTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            if (_isDocument) _documentFields() else ..._recordFields(),
            const SizedBox(height: 16),
            _PhotoPicker(labels: _text, paths: _imagePaths, onAdd: _pickPhotos, onRemove: (path) => setState(() => _imagePaths.remove(path))),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: Text(_text.save)),
          ],
        ),
      ),
    );
  }

  List<Widget> _recordFields() => switch (widget.kind) {
        VehicleRecordKind.fuel => [
            _dateField(_text.date, _date, () => _pickDate(expiry: false)),
            _field(_odometer, _text.odometer, keyboard: TextInputType.number),
            _field(_quantity, _text.quantity, keyboard: TextInputType.number),
            _field(_unit, _text.unit),
            _field(_amount, _text.amount, keyboard: TextInputType.number),
            _field(_currency, _text.currency),
            _field(_station, _text.station),
            _field(_notes, _text.notes, maxLines: 4),
          ],
        VehicleRecordKind.charging => [
            _dateField(_text.date, _date, () => _pickDate(expiry: false)),
            _field(_odometer, _text.odometer, keyboard: TextInputType.number),
            _field(_energy, _text.energy, keyboard: TextInputType.number),
            _field(_amount, _text.amount, keyboard: TextInputType.number),
            _field(_currency, _text.currency),
            _field(_provider, _text.provider),
            _field(_duration, _text.duration, keyboard: TextInputType.number),
            _field(_notes, _text.notes, maxLines: 4),
          ],
        VehicleRecordKind.maintenance => [
            _field(_title, _text.title, required: true, validator: (value) => value!.trim().isEmpty ? _text.requiredTitle : null),
            _dateField(_text.date, _date, () => _pickDate(expiry: false)),
            _field(_odometer, _text.odometer, keyboard: TextInputType.number),
            _dateField(_text.nextDueDate, _nextDueDate, () => _pickDate(expiry: false, next: true)),
            _field(_nextOdometer, _text.nextDueOdometer, keyboard: TextInputType.number),
            _field(_amount, _text.amount, keyboard: TextInputType.number),
            _field(_currency, _text.currency),
            _field(_provider, _text.provider),
            _field(_notes, _text.notes, maxLines: 4),
          ],
        VehicleRecordKind.parking => [
            _dateField(_text.startDate, _date, () => _pickDate(expiry: false)),
            _dateField(_text.endDate, _endAt, () => _pickDate(expiry: false, end: true)),
            _field(_location, _text.location),
            _field(_amount, _text.amount, keyboard: TextInputType.number),
            _field(_currency, _text.currency),
            _field(_notes, _text.notes, maxLines: 4),
          ],
        VehicleRecordKind.expense => [
            _dateField(_text.date, _date, () => _pickDate(expiry: false)),
            _field(_category, _text.category),
            _field(_amount, _text.amount, required: true, keyboard: TextInputType.number, validator: (value) => parseVehicleNumber(value ?? '') == null ? _text.requiredAmount : null),
            _field(_currency, _text.currency),
            _field(_notes, _text.notes, maxLines: 4),
          ],
        VehicleRecordKind.document => const <Widget>[],
      };

  Widget _documentFields() => Column(children: [
        DropdownButtonFormField<String>(
          initialValue: _documentKind,
          decoration: InputDecoration(labelText: _text.documentType),
          items: [
            DropdownMenuItem(value: 'insurance', child: Text(_text.insurance)),
            DropdownMenuItem(value: 'inspection', child: Text(_text.inspection)),
            DropdownMenuItem(value: 'registration', child: Text(_text.registration)),
            DropdownMenuItem(value: 'other', child: Text(_text.other)),
          ],
          onChanged: (value) => setState(() => _documentKind = value ?? 'other'),
        ),
        const SizedBox(height: 12),
        _dateField(_text.documentExpiry, _expiryDate, () => _pickDate(expiry: true)),
        _field(_notes, _text.notes, maxLines: 4),
      ]);

  Widget _field(TextEditingController controller, String label, {bool required = false, TextInputType? keyboard, int maxLines = 1, String? Function(String?)? validator}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(controller: controller, keyboardType: keyboard, maxLines: maxLines, validator: required ? validator : null, decoration: InputDecoration(labelText: label)),
      );

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(readOnly: true, initialValue: value == null ? '' : _text.formatDate(value), onTap: onTap, decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined))),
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
