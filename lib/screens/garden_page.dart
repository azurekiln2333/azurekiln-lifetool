import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../models/life_workspace.dart';
import 'domain_page_support.dart';
import 'task_page.dart';

class GardenPage extends StatefulWidget {
  const GardenPage({this.repository, super.key});

  final WorkspaceRepository? repository;

  @override
  State<GardenPage> createState() => _GardenPageState();
}

class _GardenPageState extends State<GardenPage> {
  late final WorkspaceRepository _repository =
      widget.repository ?? WorkspaceRepository();
  List<PlantRecord> _plants = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final workspace = await _repository.loadWorkspace();
      if (!mounted) return;
      setState(() {
        _plants = workspace.plants;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = DomainPageText(context).gardenLoadError;
      });
    }
  }

  Future<void> _savePlants(List<PlantRecord> plants) async {
    final workspace = await _repository.loadWorkspace();
    await _repository.saveWorkspace(workspace.copyWith(plants: plants));
    if (!mounted) return;
    setState(() => _plants = plants);
  }

  Future<void> _edit([PlantRecord? plant]) async {
    final result = await Navigator.of(context).push<PlantRecord>(
      MaterialPageRoute(builder: (_) => PlantEditorPage(plant: plant)),
    );
    if (result == null) return;
    final next = [..._plants];
    final index = next.indexWhere((entry) => entry.id == result.id);
    if (index == -1) {
      next.insert(0, result);
    } else {
      next[index] = result;
    }
    await _savePlants(next);
  }

  Future<void> _open(PlantRecord plant) async {
    final result = await Navigator.of(context).push<PlantDetailResult>(
      MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant, repository: _repository)),
    );
    if (result == null) return;
    if (result.deleted) {
      await _savePlants(_plants.where((entry) => entry.id != plant.id).toList());
    } else if (result.plant != null) {
      await _savePlants(_plants.map((entry) => entry.id == result.plant!.id ? result.plant! : entry).toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.garden)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.local_florist_outlined),
        label: Text(text.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _plants.isEmpty
                  ? _GardenEmpty(onAction: () => _edit(), text: text)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                      itemCount: _plants.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final plant = _plants[index];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                              child: const Icon(Icons.local_florist_outlined),
                            ),
                            title: Text(plant.name),
                            subtitle: Text([
                              if (plant.species.isNotEmpty) plant.species,
                              if (plant.location.isNotEmpty) plant.location,
                              _nextCareLabel(plant, text),
                            ].join(' · ')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open(plant),
                          ),
                        );
                      },
                    ),
    );
  }
}

String _nextCareLabel(PlantRecord plant, DomainPageText text) {
  final today = DateTime.now();
  final watering = plant.lastWatered?.add(Duration(days: plant.wateringIntervalDays ?? 0));
  final fertilizing = plant.lastFertilized?.add(Duration(days: plant.fertilizingIntervalDays ?? 0));
  DateTime? next;
  String? label;
  if (watering != null && (watering.isBefore(today) || fertilizing == null || watering.isBefore(fertilizing))) {
    next = watering;
    label = text.water;
  } else if (fertilizing != null) {
    next = fertilizing;
    label = text.fertilize;
  }
  if (next == null) return text.care;
  return '$label: ${formatDomainDate(next, text)}';
}

class PlantEditorPage extends StatefulWidget {
  const PlantEditorPage({this.plant, super.key});

  final PlantRecord? plant;

  @override
  State<PlantEditorPage> createState() => _PlantEditorPageState();
}

class _PlantEditorPageState extends State<PlantEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _species;
  late final TextEditingController _location;
  late final TextEditingController _light;
  late final TextEditingController _wateringInterval;
  late final TextEditingController _fertilizingInterval;
  late final TextEditingController _healthNotes;
  DateTime? _lastWatered;
  DateTime? _lastFertilized;
  DateTime? _plantedDate;
  DateTime? _harvestDate;

  @override
  void initState() {
    super.initState();
    final plant = widget.plant;
    _name = TextEditingController(text: plant?.name);
    _species = TextEditingController(text: plant?.species);
    _location = TextEditingController(text: plant?.location);
    _light = TextEditingController(text: plant?.light);
    _wateringInterval = TextEditingController(text: plant?.wateringIntervalDays?.toString());
    _fertilizingInterval = TextEditingController(text: plant?.fertilizingIntervalDays?.toString());
    _healthNotes = TextEditingController(text: plant?.healthNotes);
    _lastWatered = plant?.lastWatered;
    _lastFertilized = plant?.lastFertilized;
    _plantedDate = plant?.plantedDate;
    _harvestDate = plant?.harvestDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _location.dispose();
    _light.dispose();
    _wateringInterval.dispose();
    _fertilizingInterval.dispose();
    _healthNotes.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final previous = widget.plant;
    Navigator.pop(
      context,
      PlantRecord(
        id: previous?.id ?? newDomainId('plant'),
        name: _name.text.trim(),
        species: _species.text.trim(),
        location: _location.text.trim(),
        light: _light.text.trim(),
        wateringIntervalDays: int.tryParse(_wateringInterval.text.trim()),
        lastWatered: _lastWatered,
        fertilizingIntervalDays: int.tryParse(_fertilizingInterval.text.trim()),
        lastFertilized: _lastFertilized,
        plantedDate: _plantedDate,
        harvestDate: _harvestDate,
        healthNotes: _healthNotes.text.trim(),
        imagePaths: previous?.imagePaths ?? const [],
        careHistory: previous?.careHistory ?? const [],
        harvestHistory: previous?.harvestHistory ?? const [],
        createdAt: previous?.createdAt,
      ),
    );
  }

  Future<void> _pickDate(DateTime? current, ValueChanged<DateTime> update) async {
    final selected = await chooseDomainDate(context, current);
    if (selected != null && mounted) setState(() => update(selected));
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.plant == null ? text.add : text.edit)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(text.plantDetails, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(controller: _name, autofocus: widget.plant == null, decoration: InputDecoration(labelText: text.name), validator: (value) => requiredDomainText(value ?? '', text)),
            const SizedBox(height: 12),
            TextFormField(controller: _species, decoration: InputDecoration(labelText: text.species)),
            const SizedBox(height: 12),
            TextFormField(controller: _location, decoration: InputDecoration(labelText: text.location)),
            const SizedBox(height: 12),
            TextFormField(controller: _light, decoration: InputDecoration(labelText: text.light)),
            const SizedBox(height: 12),
            TextFormField(controller: _wateringInterval, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: text.wateringInterval)),
            const SizedBox(height: 12),
            _DateField(label: text.lastWatered, value: formatDomainDate(_lastWatered, text), onTap: () => _pickDate(_lastWatered, (value) => _lastWatered = value), onClear: _lastWatered == null ? null : () => setState(() => _lastWatered = null)),
            const SizedBox(height: 12),
            TextFormField(controller: _fertilizingInterval, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: text.fertilizingInterval)),
            const SizedBox(height: 12),
            _DateField(label: text.lastFertilized, value: formatDomainDate(_lastFertilized, text), onTap: () => _pickDate(_lastFertilized, (value) => _lastFertilized = value), onClear: _lastFertilized == null ? null : () => setState(() => _lastFertilized = null)),
            const SizedBox(height: 12),
            _DateField(label: text.plantedDate, value: formatDomainDate(_plantedDate, text), onTap: () => _pickDate(_plantedDate, (value) => _plantedDate = value), onClear: _plantedDate == null ? null : () => setState(() => _plantedDate = null)),
            const SizedBox(height: 12),
            _DateField(label: text.harvestDate, value: formatDomainDate(_harvestDate, text), onTap: () => _pickDate(_harvestDate, (value) => _harvestDate = value), onClear: _harvestDate == null ? null : () => setState(() => _harvestDate = null)),
            const SizedBox(height: 12),
            TextFormField(controller: _healthNotes, maxLines: 4, decoration: InputDecoration(labelText: text.healthNotes)),
            const SizedBox(height: 28),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: Text(text.save)),
          ],
        ),
      ),
    );
  }
}

class PlantDetailResult {
  const PlantDetailResult({this.plant, this.deleted = false});

  const PlantDetailResult.deleted() : plant = null, deleted = true;

  final PlantRecord? plant;
  final bool deleted;
}

class PlantDetailPage extends StatefulWidget {
  const PlantDetailPage({required this.plant, this.repository, super.key});

  final PlantRecord plant;
  final WorkspaceRepository? repository;

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  late PlantRecord _plant = widget.plant;

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<PlantRecord>(MaterialPageRoute(builder: (_) => PlantEditorPage(plant: _plant)));
    if (updated != null && mounted) setState(() => _plant = updated);
  }

  Future<void> _addTask() async {
    final repository = widget.repository;
    if (repository == null) return;
    final task = await Navigator.of(context).push<LifeTask>(
      MaterialPageRoute(
        builder: (_) => const TaskEditorPage(initialDomain: 'plant'),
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
            linkedId: _plant.id,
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
    final text = DomainPageText(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(text.delete),
        content: Text(text.deletePrompt),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(text.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(text.confirm)),
        ],
      ),
    );
    if (confirmed == true && mounted) Navigator.pop(context, const PlantDetailResult.deleted());
  }

  void _recordCare(String kind) {
    final now = DateTime.now();
    final event = PlantCareEvent(id: newDomainId('care'), plantId: _plant.id, kind: kind, date: now);
    setState(() {
      _plant = _withPlant(
        _plant,
        lastWatered: kind == 'water' ? now : _plant.lastWatered,
        lastFertilized: kind == 'fertilize' ? now : _plant.lastFertilized,
        careHistory: [event, ..._plant.careHistory],
      );
    });
  }

  Future<void> _addHarvest() async {
    final event = await Navigator.of(context).push<PlantHarvestEvent>(MaterialPageRoute(builder: (_) => PlantHarvestEditorPage(plantId: _plant.id)));
    if (event != null && mounted) setState(() => _plant = _withPlant(_plant, harvestHistory: [event, ..._plant.harvestHistory], harvestDate: event.date));
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_plant.name),
        actions: [
          if (widget.repository != null)
            IconButton(
              tooltip: text.addTask,
              onPressed: _addTask,
              icon: const Icon(Icons.task_alt_outlined),
            ),
          IconButton(tooltip: text.edit, onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          IconButton(tooltip: text.delete, onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _PlantSummary(plant: _plant, text: text),
          const SizedBox(height: 20),
          Text(text.care, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(children: [Expanded(child: FilledButton.icon(onPressed: () => _recordCare('water'), icon: const Icon(Icons.water_drop_outlined), label: Text(text.water))), const SizedBox(width: 12), Expanded(child: FilledButton.tonalIcon(onPressed: () => _recordCare('fertilize'), icon: const Icon(Icons.grass_outlined), label: Text(text.fertilize)))]),
          const SizedBox(height: 24),
          _HistorySection(
            title: text.careHistory,
            emptyText: text.noHistory,
            children: _plant.careHistory.map((event) => ListTile(leading: const Icon(Icons.event_available_outlined), title: Text(text.careKind(event.kind)), subtitle: Text('${formatDomainDate(event.date, text)}${event.notes.isEmpty ? '' : ' · ${event.notes}'}'))).toList(),
          ),
          const SizedBox(height: 20),
          Row(children: [Expanded(child: Text(text.harvestHistory, style: Theme.of(context).textTheme.titleLarge)), TextButton.icon(onPressed: _addHarvest, icon: const Icon(Icons.add, size: 18), label: Text(text.addHarvest))]),
          const SizedBox(height: 8),
          if (_plant.harvestHistory.isEmpty)
            Card(child: Padding(padding: const EdgeInsets.all(18), child: Text(text.noHistory)))
          else
            ..._plant.harvestHistory.map((event) => Card(child: ListTile(leading: const Icon(Icons.shopping_basket_outlined), title: Text(_harvestTitle(event, text)), subtitle: Text('${formatDomainDate(event.date, text)}${event.notes.isEmpty ? '' : ' · ${event.notes}'}')))),
          const SizedBox(height: 24),
          FilledButton.icon(key: const Key('plant-detail-save'), onPressed: () => Navigator.pop(context, PlantDetailResult(plant: _plant)), icon: const Icon(Icons.check), label: Text(text.saved)),
        ],
      ),
    );
  }
}

String _harvestTitle(PlantHarvestEvent event, DomainPageText text) {
  if (event.quantity == null) return text.harvestHistory;
  return '${event.quantity}${event.unit.isEmpty ? '' : ' ${event.unit}'}';
}

class PlantHarvestEditorPage extends StatefulWidget {
  const PlantHarvestEditorPage({required this.plantId, super.key});

  final String plantId;

  @override
  State<PlantHarvestEditorPage> createState() => _PlantHarvestEditorPageState();
}

class _PlantHarvestEditorPageState extends State<PlantHarvestEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _unit = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _quantity.dispose();
    _unit.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, PlantHarvestEvent(id: newDomainId('harvest'), plantId: widget.plantId, date: _date, quantity: double.tryParse(_quantity.text.trim()), unit: _unit.text.trim(), notes: _notes.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.addHarvest)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _DateField(label: text.date, value: formatDomainDate(_date, text), onTap: () async {
              final date = await chooseDomainDate(context, _date);
              if (date != null && mounted) setState(() => _date = date);
            }),
            const SizedBox(height: 12),
            TextFormField(controller: _quantity, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: text.quantity)),
            const SizedBox(height: 12),
            TextFormField(controller: _unit, decoration: InputDecoration(labelText: text.unit)),
            const SizedBox(height: 12),
            TextFormField(controller: _notes, maxLines: 4, decoration: InputDecoration(labelText: text.notes)),
            const SizedBox(height: 28),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: Text(text.save)),
          ],
        ),
      ),
    );
  }
}

PlantRecord _withPlant(
  PlantRecord plant, {
  DateTime? lastWatered,
  DateTime? lastFertilized,
  DateTime? harvestDate,
  List<PlantCareEvent>? careHistory,
  List<PlantHarvestEvent>? harvestHistory,
}) => PlantRecord(
      id: plant.id,
      name: plant.name,
      species: plant.species,
      location: plant.location,
      light: plant.light,
      wateringIntervalDays: plant.wateringIntervalDays,
      lastWatered: lastWatered ?? plant.lastWatered,
      fertilizingIntervalDays: plant.fertilizingIntervalDays,
      lastFertilized: lastFertilized ?? plant.lastFertilized,
      plantedDate: plant.plantedDate,
      harvestDate: harvestDate ?? plant.harvestDate,
      healthNotes: plant.healthNotes,
      imagePaths: plant.imagePaths,
      careHistory: careHistory ?? plant.careHistory,
      harvestHistory: harvestHistory ?? plant.harvestHistory,
      createdAt: plant.createdAt,
    );

class _GardenEmpty extends StatelessWidget {
  const _GardenEmpty({required this.onAction, required this.text});

  final VoidCallback onAction;
  final DomainPageText text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.local_florist_outlined, size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(text.noPlants, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(text.plantDescription, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add), label: Text(text.add)),
          ]),
        ),
      );
}

class _PlantSummary extends StatelessWidget {
  const _PlantSummary({required this.plant, required this.text});

  final PlantRecord plant;
  final DomainPageText text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.local_florist_outlined), const SizedBox(width: 10), Expanded(child: Text(plant.species.isEmpty ? text.gardenPlant : plant.species, style: Theme.of(context).textTheme.titleMedium))]),
            const Divider(height: 24),
            if (plant.location.isNotEmpty) _SummaryLine(label: text.location, value: plant.location),
            if (plant.light.isNotEmpty) _SummaryLine(label: text.light, value: plant.light),
            if (plant.wateringIntervalDays != null) _SummaryLine(label: text.wateringInterval, value: '${plant.wateringIntervalDays}'),
            if (plant.fertilizingIntervalDays != null) _SummaryLine(label: text.fertilizingInterval, value: '${plant.fertilizingIntervalDays}'),
            _SummaryLine(label: text.lastWatered, value: formatDomainDate(plant.lastWatered, text)),
            _SummaryLine(label: text.lastFertilized, value: formatDomainDate(plant.lastFertilized, text)),
            if (plant.healthNotes.isNotEmpty) _SummaryLine(label: text.healthNotes, value: plant.healthNotes),
          ]),
        ),
      );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 140, child: Text(label)), const SizedBox(width: 12), Expanded(child: Text(value))]));
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.title, required this.emptyText, required this.children});

  final String title;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 8), if (children.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(18), child: Text(emptyText))) else ...children.map((child) => Card(child: child))]);
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap, this.onClear});

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => TextFormField(key: ValueKey('$label$value'), readOnly: true, onTap: onTap, initialValue: value, decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.calendar_today_outlined), suffixIcon: onClear == null ? null : IconButton(onPressed: onClear, icon: const Icon(Icons.clear))));
}
