import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../l10n/vehicle_localizations.dart';
import '../models/vehicle.dart';
import 'vehicle_detail_page.dart';
import 'vehicle_editor_page.dart';

class VehicleListPage extends StatefulWidget {
  const VehicleListPage({
    required this.vehicles,
    this.onChanged,
    this.labels,
    this.repository,
    super.key,
  });

  final List<Vehicle> vehicles;
  final ValueChanged<List<Vehicle>>? onChanged;
  final VehicleLabels? labels;
  final WorkspaceRepository? repository;

  @override
  State<VehicleListPage> createState() => _VehicleListPageState();
}

class _VehicleListPageState extends State<VehicleListPage> {
  late List<Vehicle> _vehicles = [...widget.vehicles];

  @override
  void didUpdateWidget(covariant VehicleListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vehicles != widget.vehicles) {
      _vehicles = [...widget.vehicles];
    }
  }

  VehicleLabels get _text => widget.labels ?? VehicleLabels.fromContext(context);

  void _changed(List<Vehicle> value) {
    setState(() => _vehicles = [...value]);
    widget.onChanged?.call([...value]);
  }

  Future<void> _add() async {
    final vehicle = await Navigator.of(context).push<Vehicle>(
      MaterialPageRoute(builder: (_) => VehicleEditorPage(labels: widget.labels)),
    );
    if (vehicle == null) return;
    _changed([..._vehicles, vehicle]);
  }

  Future<void> _open(Vehicle vehicle) async {
    final result = await Navigator.of(context).push<VehicleDetailResult>(
      MaterialPageRoute(
        builder: (_) => VehicleDetailPage(
          vehicle: vehicle,
          labels: widget.labels,
          repository: widget.repository,
        ),
      ),
    );
    if (result == null) return;
    if (result.deleted) {
      _changed(_vehicles.where((item) => item.id != vehicle.id).toList());
    } else if (result.vehicle != null) {
      _changed([
        for (final item in _vehicles)
          if (item.id == result.vehicle!.id) result.vehicle! else item,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_text.vehicles)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(_text.addVehicle),
      ),
      body: _vehicles.isEmpty
          ? _EmptyVehicles(text: _text, onAdd: _add)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: _vehicles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final vehicle = _vehicles[index];
                final subtitle = [
                  if (vehicle.make.isNotEmpty || vehicle.model.isNotEmpty)
                    '${vehicle.make} ${vehicle.model}'.trim(),
                  if (vehicle.plate.isNotEmpty) vehicle.plate,
                  if (vehicle.odometer != null)
                    '${vehicle.odometer!.toStringAsFixed(0)} km',
                ].join(' · ');
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.directions_car_outlined,
                          color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ),
                    title: Text(vehicle.name),
                    subtitle: Text(subtitle.isEmpty ? _text.vehicleDetails : subtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(vehicle),
                  ),
                );
              },
            ),
    );
  }
}

class _EmptyVehicles extends StatelessWidget {
  const _EmptyVehicles({required this.text, required this.onAdd});

  final VehicleLabels text;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_car_outlined,
                  size: 64, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(text.noVehicles, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(text.noVehiclesDescription, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(text.addVehicle)),
            ],
          ),
        ),
      );
}
