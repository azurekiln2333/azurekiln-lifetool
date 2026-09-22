import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../l10n/vehicle_localizations.dart';
import '../models/life_workspace.dart';
import '../services/image_asset_store.dart';
import '../services/image_asset_provider.dart';
import '../services/image_picker_service.dart';
import 'media_preview_page.dart';
import 'vehicle_editor_page.dart';
import 'vehicle_record_editor_page.dart';
import 'vehicle_support.dart';
import 'task_page.dart';

class VehicleDetailResult {
  const VehicleDetailResult({this.vehicle, this.deleted = false});
  const VehicleDetailResult.deleted() : vehicle = null, deleted = true;

  final Vehicle? vehicle;
  final bool deleted;
}

class VehicleDetailPage extends StatefulWidget {
  const VehicleDetailPage({required this.vehicle, this.labels, this.repository, super.key});

  final Vehicle vehicle;
  final VehicleLabels? labels;
  final WorkspaceRepository? repository;

  @override
  State<VehicleDetailPage> createState() => _VehicleDetailPageState();
}

class _VehicleDetailPageState extends State<VehicleDetailPage> {
  late Vehicle _vehicle = widget.vehicle;

  VehicleLabels get _text => widget.labels ?? VehicleLabels.fromContext(context);

  String _energyLabel(String value) => switch (value) {
        'fuel' => _text.fuel,
        'hybrid' => _text.hybrid,
        'electric' => _text.electric,
        _ => _text.other,
      };

  Future<void> _edit() async {
    final value = await Navigator.of(context).push<Vehicle>(
      MaterialPageRoute(builder: (_) => VehicleEditorPage(vehicle: _vehicle, labels: widget.labels)),
    );
    if (value != null && mounted) setState(() => _vehicle = value);
  }

  Future<void> _addTask() async {
    final repository = widget.repository;
    if (repository == null) return;
    final task = await Navigator.of(context).push<LifeTask>(
      MaterialPageRoute(
        builder: (_) => const TaskEditorPage(initialDomain: 'vehicle'),
      ),
    );
    if (task == null) return;
    final workspace = await repository.loadWorkspace();
    await repository.saveWorkspace(
      workspace.copyWith(
        tasks: [
          ...workspace.tasks,
          LifeTask(
            id: task.id,
            title: task.title,
            domain: task.domain,
            linkedId: _vehicle.id,
            dueDate: task.dueDate,
            repeatRule: task.repeatRule,
            priority: task.priority,
            notes: task.notes,
            imagePaths: task.imagePaths,
            createdAt: task.createdAt,
          ),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_text.confirmDeleteTitle),
        content: Text(_text.confirmDeleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(_text.cancel)),
          FilledButton.tonal(onPressed: () => Navigator.pop(dialogContext, true), child: Text(_text.delete)),
        ],
      ),
    );
    if (confirmed == true && mounted) Navigator.pop(context, const VehicleDetailResult.deleted());
  }

  Future<void> _editRecord(VehicleRecordKind kind, Object record) async {
    await _addRecord(kind, existing: record);
  }

  Future<void> _addRecord(
    VehicleRecordKind kind, {
    String? documentKind,
    Object? existing,
  }) async {
    final page = switch (kind) {
      VehicleRecordKind.fuel => VehicleFuelEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleFuelEntry?, labels: widget.labels),
      VehicleRecordKind.charging => VehicleChargingEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleChargeEntry?, labels: widget.labels),
      VehicleRecordKind.maintenance => VehicleMaintenanceEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleMaintenanceEntry?, labels: widget.labels),
      VehicleRecordKind.parking => VehicleParkingEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleParkingEntry?, labels: widget.labels),
      VehicleRecordKind.expense => VehicleExpenseEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleExpenseEntry?, labels: widget.labels),
      VehicleRecordKind.document => VehicleDocumentEditorPage(vehicleId: _vehicle.id, entry: existing as VehicleDocument?, initialKind: documentKind, labels: widget.labels),
    };
    final record = await Navigator.of(context).push<Object>(MaterialPageRoute(builder: (_) => page));
    if (record == null || !mounted) return;
    setState(() {
      _vehicle = switch (record) {
        VehicleFuelEntry value => vehicleCopyWith(_vehicle, fuelEntries: _replace(_vehicle.fuelEntries, value)),
        VehicleChargeEntry value => vehicleCopyWith(_vehicle, chargeEntries: _replace(_vehicle.chargeEntries, value)),
        VehicleMaintenanceEntry value => vehicleCopyWith(_vehicle, maintenanceEntries: _replace(_vehicle.maintenanceEntries, value)),
        VehicleParkingEntry value => vehicleCopyWith(_vehicle, parkingEntries: _replace(_vehicle.parkingEntries, value)),
        VehicleExpenseEntry value => vehicleCopyWith(_vehicle, expenseEntries: _replace(_vehicle.expenseEntries, value)),
        VehicleDocument value => vehicleCopyWith(_vehicle, documents: _replace(_vehicle.documents, value)),
        _ => _vehicle,
      };
    });
  }

  List<T> _replace<T extends Object>(List<T> values, T value) {
    final index = values.indexWhere((item) => (item as dynamic).id == (value as dynamic).id);
    if (index == -1) return [...values, value];
    return [...values]..[index] = value;
  }

  Future<void> _addPhotos() async {
    try {
      final files = await ImagePickerService.pickImages();
      if (files.isEmpty) return;
      final paths = <String>[];
      for (final file in files) {
        paths.add(await imageAssetStore.saveBytes(
          itemId: _vehicle.id,
          bytes: file.bytes,
          originalName: file.name,
          role: 'vehicle',
        ));
      }
      if (mounted) setState(() => _vehicle = vehicleCopyWith(_vehicle, imagePaths: [..._vehicle.imagePaths, ...paths]));
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_text.photoFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final costs = _vehicle.expenseEntries.fold<double>(0, (sum, entry) => sum + entry.amount) +
        _vehicle.fuelEntries.fold<double>(0, (sum, entry) => sum + (entry.amount ?? 0)) +
        _vehicle.chargeEntries.fold<double>(0, (sum, entry) => sum + (entry.amount ?? 0)) +
        _vehicle.maintenanceEntries.fold<double>(0, (sum, entry) => sum + (entry.amount ?? 0)) +
        _vehicle.parkingEntries.fold<double>(0, (sum, entry) => sum + (entry.amount ?? 0));
    return Scaffold(
      appBar: AppBar(
        title: Text(_vehicle.name),
        actions: [
          if (widget.repository != null)
            IconButton(
              tooltip: _text.addTask,
              onPressed: _addTask,
              icon: const Icon(Icons.task_alt_outlined),
            ),
          IconButton(tooltip: _text.edit, onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          IconButton(tooltip: _text.delete, onPressed: _delete, icon: const Icon(Icons.delete_outline)),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _vehicleHeader(),
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            Expanded(child: _metric(_text.totalCosts, _text.amountValue(costs, 'CNY'))),
            Expanded(child: _metric(_text.odometer, _vehicle.odometer == null ? '-' : '${_vehicle.odometer!.toStringAsFixed(0)} km')),
          ]))),
          const SizedBox(height: 24),
          _section(_text.fuelRecords, _vehicle.fuelEntries.length, _text.addFuel, VehicleRecordKind.fuel, _vehicle.fuelEntries.map((entry) => '${_text.formatDate(entry.date)} · ${entry.amount == null ? '-' : _text.amountValue(entry.amount!, entry.currency)}').toList(), onTap: (index) => _editRecord(VehicleRecordKind.fuel, _vehicle.fuelEntries[index])),
          _section(_text.chargingRecords, _vehicle.chargeEntries.length, _text.addCharging, VehicleRecordKind.charging, _vehicle.chargeEntries.map((entry) => '${_text.formatDate(entry.date)} · ${entry.amount == null ? '-' : _text.amountValue(entry.amount!, entry.currency)}').toList(), onTap: (index) => _editRecord(VehicleRecordKind.charging, _vehicle.chargeEntries[index])),
          _section(_text.maintenanceRecords, _vehicle.maintenanceEntries.length, _text.addMaintenance, VehicleRecordKind.maintenance, _vehicle.maintenanceEntries.map((entry) => '${entry.title} · ${_text.formatDate(entry.date)}').toList(), onTap: (index) => _editRecord(VehicleRecordKind.maintenance, _vehicle.maintenanceEntries[index])),
          _section(_text.parkingRecords, _vehicle.parkingEntries.length, _text.addParking, VehicleRecordKind.parking, _vehicle.parkingEntries.map((entry) => '${entry.location.isEmpty ? _text.location : entry.location} · ${_text.formatDate(entry.startAt)}').toList(), onTap: (index) => _editRecord(VehicleRecordKind.parking, _vehicle.parkingEntries[index])),
          _section(_text.expenseRecords, _vehicle.expenseEntries.length, _text.addExpense, VehicleRecordKind.expense, _vehicle.expenseEntries.map((entry) => '${entry.category} · ${_text.amountValue(entry.amount, entry.currency)}').toList(), onTap: (index) => _editRecord(VehicleRecordKind.expense, _vehicle.expenseEntries[index])),
          _documentSection(),
          _photoSection(),
          if (_vehicle.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_text.notes, style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 8), Text(_vehicle.notes)]))),
          ],
        ],
      ),
    );
  }

  Widget _vehicleHeader() => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [CircleAvatar(radius: 28, child: Icon(Icons.directions_car_outlined, color: Theme.of(context).colorScheme.onPrimaryContainer)), const SizedBox(width: 14), Expanded(child: Text([_vehicle.make, _vehicle.model].where((value) => value.isNotEmpty).join(' ').isEmpty ? _text.vehicleDetails : [_vehicle.make, _vehicle.model].where((value) => value.isNotEmpty).join(' '), style: Theme.of(context).textTheme.titleLarge))]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [if (_vehicle.plate.isNotEmpty) Chip(label: Text(_vehicle.plate)), if (_vehicle.vin.isNotEmpty) Chip(label: Text('VIN ${_vehicle.vin}')), Chip(label: Text(_energyLabel(_vehicle.energyType)))]),
            if (_vehicle.insuranceDate != null || _vehicle.inspectionDate != null) ...[
              const Divider(height: 24),
              if (_vehicle.insuranceDate != null) Text('${_text.insuranceDate}: ${_text.formatDate(_vehicle.insuranceDate!)}'),
              if (_vehicle.inspectionDate != null) Text('${_text.inspectionDate}: ${_text.formatDate(_vehicle.inspectionDate!)}'),
            ],
          ]),
        ),
      );

  Widget _metric(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: Theme.of(context).textTheme.bodySmall), const SizedBox(height: 4), Text(value, style: Theme.of(context).textTheme.titleMedium)]);

  Widget _section(String title, int count, String addLabel, VehicleRecordKind kind, List<String> rows, {ValueChanged<int>? onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Column(children: [
              Row(children: [Expanded(child: Text('$title  ·  $count', style: Theme.of(context).textTheme.titleMedium)), IconButton(tooltip: addLabel, onPressed: () => _addRecord(kind), icon: const Icon(Icons.add))]),
              if (rows.isEmpty) ListTile(contentPadding: EdgeInsets.zero, title: Text(_text.noRecords)),
              for (var index = 0; index < rows.length; index++) ListTile(contentPadding: EdgeInsets.zero, dense: true, leading: const Icon(Icons.receipt_long_outlined), title: Text(rows[index]), onTap: onTap == null ? null : () => onTap(index)),
            ]),
          ),
        ),
      );

  Widget _documentSection() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 8, 8), child: Column(children: [
          Row(children: [Expanded(child: Text('${_text.insuranceAndInspection}  ·  ${_vehicle.documents.length}', style: Theme.of(context).textTheme.titleMedium)), IconButton(tooltip: _text.addDocument, onPressed: () => _addRecord(VehicleRecordKind.document), icon: const Icon(Icons.add))]),
          Wrap(spacing: 8, children: [OutlinedButton.icon(onPressed: () => _addRecord(VehicleRecordKind.document, documentKind: 'insurance'), icon: const Icon(Icons.shield_outlined), label: Text(_text.addInsurance)), OutlinedButton.icon(onPressed: () => _addRecord(VehicleRecordKind.document, documentKind: 'inspection'), icon: const Icon(Icons.fact_check_outlined), label: Text(_text.addInspection))]),
          if (_vehicle.documents.isEmpty) ListTile(contentPadding: EdgeInsets.zero, title: Text(_text.noRecords)),
          for (final document in _vehicle.documents) ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.description_outlined), title: Text(switch (document.kind) { 'insurance' => _text.insurance, 'inspection' => _text.inspection, 'registration' => _text.registration, _ => _text.other }), subtitle: document.expiryDate == null ? null : Text('${_text.inspectionDate}: ${_text.formatDate(document.expiryDate!)}'), onTap: () => _editRecord(VehicleRecordKind.document, document)),
        ]))),
      );

  Widget _photoSection() => Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('${_text.photos}  ·  ${_text.photosCount(_vehicle.imagePaths.length)}', style: Theme.of(context).textTheme.titleMedium)), IconButton(tooltip: _text.addPhotos, onPressed: _addPhotos, icon: const Icon(Icons.add_photo_alternate_outlined))]),
        if (_vehicle.imagePaths.isEmpty) Text(_text.noRecords)
        else SizedBox(height: 84, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: _vehicle.imagePaths.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (context, index) {
          final path = _vehicle.imagePaths[index];
          return FutureBuilder<String?>(
            future: imageAssetStore.absolutePath(path),
            builder: (context, snapshot) {
              final provider = snapshot.data == null
                  ? null
                  : imageProviderForPath(snapshot.data!);
              return GestureDetector(
                onTap: () => _openPreview(index),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: provider == null
                      ? Container(
                          width: 84,
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: const Icon(Icons.broken_image_outlined),
                        )
                      : Image(
                          image: provider,
                          width: 84,
                          height: 84,
                          fit: BoxFit.cover,
                        ),
                ),
              );
            },
          );
        })),
      ])));

  Future<void> _openPreview(int index) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => MediaPreviewPage(paths: _vehicle.imagePaths, initialPage: index)));
  }
}
