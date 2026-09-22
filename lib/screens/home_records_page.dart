import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../models/life_workspace.dart';
import 'domain_page_support.dart';
import 'task_page.dart';

class HomeRecordsPage extends StatefulWidget {
  const HomeRecordsPage({this.repository, super.key});

  final WorkspaceRepository? repository;

  @override
  State<HomeRecordsPage> createState() => _HomeRecordsPageState();
}

class _HomeRecordsPageState extends State<HomeRecordsPage> {
  late final WorkspaceRepository _repository =
      widget.repository ?? WorkspaceRepository();
  List<HomeRecord> _homes = const [];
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
        _homes = workspace.homes;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = DomainPageText(context).homeLoadError;
      });
    }
  }

  Future<void> _saveHomes(List<HomeRecord> homes) async {
    final workspace = await _repository.loadWorkspace();
    await _repository.saveWorkspace(workspace.copyWith(homes: homes));
    if (!mounted) return;
    setState(() => _homes = homes);
  }

  Future<void> _edit([HomeRecord? home]) async {
    final result = await Navigator.of(context).push<HomeRecord>(
      MaterialPageRoute(builder: (_) => HomeEditorPage(home: home)),
    );
    if (result == null) return;
    final next = [..._homes];
    final index = next.indexWhere((entry) => entry.id == result.id);
    if (index == -1) {
      next.insert(0, result);
    } else {
      next[index] = result;
    }
    await _saveHomes(next);
  }

  Future<void> _open(HomeRecord home) async {
    final result = await Navigator.of(context).push<HomeDetailResult>(
      MaterialPageRoute(builder: (_) => HomeDetailPage(home: home, repository: _repository)),
    );
    if (result == null) return;
    if (result.deleted) {
      await _saveHomes(_homes.where((entry) => entry.id != home.id).toList());
    } else if (result.home != null) {
      final next = _homes
          .map((entry) => entry.id == result.home!.id ? result.home! : entry)
          .toList();
      await _saveHomes(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.home)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_home_work_outlined),
        label: Text(text.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _homes.isEmpty
                  ? _EmptyDomainState(
                      icon: Icons.home_work_outlined,
                      title: text.noHomes,
                      description: text.homeDescription,
                      actionLabel: text.add,
                      onAction: () => _edit(),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                      itemCount: _homes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final home = _homes[index];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: const Icon(Icons.home_work_outlined),
                            ),
                  title: Text(home.name),
                            subtitle: Text(
                              [
                                if (home.room.isNotEmpty) home.room,
                                '${home.assets.length} ${text.assets.toLowerCase()}',
                                '${home.maintenanceEntries.length} ${text.maintenance.toLowerCase()}',
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open(home),
                          ),
                        );
                      },
                    ),
    );
  }
}

class HomeEditorPage extends StatefulWidget {
  const HomeEditorPage({this.home, super.key});

  final HomeRecord? home;

  @override
  State<HomeEditorPage> createState() => _HomeEditorPageState();
}

class _HomeEditorPageState extends State<HomeEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _room;
  late final TextEditingController _status;
  late final TextEditingController _cost;
  late final TextEditingController _notes;
  String _kind = 'home';
  DateTime? _nextMaintenance;

  @override
  void initState() {
    super.initState();
    final home = widget.home;
    _name = TextEditingController(text: home?.name);
    _room = TextEditingController(text: home?.room);
    _status = TextEditingController(text: home?.status);
    _cost = TextEditingController(text: home?.cost?.toString());
    _notes = TextEditingController(text: home?.notes);
    _kind = home?.kind.isNotEmpty == true ? home!.kind : 'home';
    _nextMaintenance = home?.nextMaintenance;
  }

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _status.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final previous = widget.home;
    Navigator.pop(
      context,
      HomeRecord(
        id: previous?.id ?? newDomainId('home'),
        name: _name.text.trim(),
        kind: _kind,
        room: _room.text.trim(),
        status: _status.text.trim(),
        nextMaintenance: _nextMaintenance,
        cost: double.tryParse(_cost.text.trim()),
        currency: previous?.currency ?? 'CNY',
        notes: _notes.text.trim(),
        imagePaths: previous?.imagePaths ?? const [],
        attachmentPaths: previous?.attachmentPaths ?? const {},
        assets: previous?.assets ?? const [],
        maintenanceEntries: previous?.maintenanceEntries ?? const [],
        createdAt: previous?.createdAt,
      ),
    );
  }

  Future<void> _pickNextMaintenance() async {
    final selected = await chooseDomainDate(context, _nextMaintenance);
    if (selected != null && mounted) setState(() => _nextMaintenance = selected);
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.home == null ? text.add : text.edit)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(text.homeDetails, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              autofocus: widget.home == null,
              decoration: InputDecoration(labelText: text.name),
              validator: (value) => requiredDomainText(value ?? '', text),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: text.type),
              items: [
                DropdownMenuItem(value: 'home', child: Text(text.home)),
                DropdownMenuItem(value: 'room', child: Text(text.assetKindRoom)),
                DropdownMenuItem(value: 'property', child: Text(text.type)),
              ],
              onChanged: (value) => setState(() => _kind = value ?? 'home'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _room, decoration: InputDecoration(labelText: text.room)),
            const SizedBox(height: 12),
            TextFormField(controller: _status, decoration: InputDecoration(labelText: text.status)),
            const SizedBox(height: 12),
            _DateField(
              label: text.nextMaintenance,
              value: formatDomainDate(_nextMaintenance, text),
              onTap: _pickNextMaintenance,
              onClear: _nextMaintenance == null ? null : () => setState(() => _nextMaintenance = null),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cost,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: text.cost),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _notes, maxLines: 4, decoration: InputDecoration(labelText: text.notes)),
            const SizedBox(height: 28),
            FilledButton.icon(key: const Key('home-editor-save'), onPressed: _save, icon: const Icon(Icons.check), label: Text(text.save)),
          ],
        ),
      ),
    );
  }
}

class HomeDetailResult {
  const HomeDetailResult({this.home, this.deleted = false});

  const HomeDetailResult.deleted() : home = null, deleted = true;

  final HomeRecord? home;
  final bool deleted;
}

class HomeDetailPage extends StatefulWidget {
  const HomeDetailPage({required this.home, this.repository, super.key});

  final HomeRecord home;
  final WorkspaceRepository? repository;

  @override
  State<HomeDetailPage> createState() => _HomeDetailPageState();
}

class _HomeDetailPageState extends State<HomeDetailPage> {
  late HomeRecord _home = widget.home;

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<HomeRecord>(
      MaterialPageRoute(builder: (_) => HomeEditorPage(home: _home)),
    );
    if (updated != null && mounted) setState(() => _home = updated);
  }

  Future<void> _addTask() async {
    final repository = widget.repository;
    if (repository == null) return;
    final task = await Navigator.of(context).push<LifeTask>(
      MaterialPageRoute(
        builder: (_) => const TaskEditorPage(initialDomain: 'home'),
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
            linkedId: _home.id,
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
    if (confirmed == true && mounted) Navigator.pop(context, const HomeDetailResult.deleted());
  }

  Future<void> _addAsset() async {
    final asset = await Navigator.of(context).push<HomeAsset>(
      MaterialPageRoute(builder: (_) => HomeAssetEditorPage(homeId: _home.id)),
    );
    if (asset != null && mounted) {
      setState(() => _home = _withHomeAssets(_home, [..._home.assets, asset]));
    }
  }

  Future<void> _editAsset(HomeAsset asset) async {
    final updated = await Navigator.of(context).push<HomeAsset>(
      MaterialPageRoute(builder: (_) => HomeAssetEditorPage(homeId: _home.id, asset: asset)),
    );
    if (updated != null && mounted) {
      setState(() => _home = _withHomeAssets(_home, _home.assets.map((value) => value.id == updated.id ? updated : value).toList()));
    }
  }

  Future<void> _addMaintenance() async {
    final entry = await Navigator.of(context).push<HomeMaintenance>(
      MaterialPageRoute(builder: (_) => HomeMaintenanceEditorPage(homeId: _home.id)),
    );
    if (entry != null && mounted) {
      setState(() => _home = _withHomeMaintenance(_home, [..._home.maintenanceEntries, entry]));
    }
  }

  Future<void> _editMaintenance(HomeMaintenance entry) async {
    final updated = await Navigator.of(context).push<HomeMaintenance>(
      MaterialPageRoute(builder: (_) => HomeMaintenanceEditorPage(homeId: _home.id, entry: entry)),
    );
    if (updated != null && mounted) {
      setState(() => _home = _withHomeMaintenance(_home, _home.maintenanceEntries.map((value) => value.id == updated.id ? updated : value).toList()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_home.name),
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
          _SummaryCard(
            icon: Icons.home_work_outlined,
            title: text.homeKind(_home.kind),
            rows: [
              if (_home.room.isNotEmpty) _SummaryRow(text.room, _home.room),
              if (_home.status.isNotEmpty) _SummaryRow(text.status, _home.status),
              if (_home.nextMaintenance != null) _SummaryRow(text.nextMaintenance, formatDomainDate(_home.nextMaintenance, text)),
              if (_home.cost != null) _SummaryRow(text.cost, '${_home.currency} ${_home.cost!.toStringAsFixed(2)}'),
              if (_home.notes.isNotEmpty) _SummaryRow(text.notes, _home.notes),
            ],
          ),
          const SizedBox(height: 24),
          _SectionHeader(title: text.assets, actionLabel: text.addAsset, onAction: _addAsset),
          const SizedBox(height: 8),
          if (_home.assets.isEmpty)
            _InlineEmpty(text: text.addAsset)
          else
            ..._home.assets.map(
              (asset) => Card(
                child: ListTile(
                  leading: const Icon(Icons.devices_other_outlined),
                  title: Text(asset.name),
                  subtitle: Text([text.assetKind(asset.kind), if (asset.room.isNotEmpty) asset.room].join(' · ')),
                  trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editAsset(asset)),
                ),
              ),
            ),
          const SizedBox(height: 24),
          _SectionHeader(title: text.maintenance, actionLabel: text.addMaintenance, onAction: _addMaintenance),
          const SizedBox(height: 8),
          if (_home.maintenanceEntries.isEmpty)
            _InlineEmpty(text: text.addMaintenance)
          else
            ..._home.maintenanceEntries.map(
              (entry) => Card(
                child: ListTile(
                  leading: Icon(entry.completed ? Icons.check_circle_outline : Icons.build_outlined),
                  title: Text(entry.title),
                  subtitle: Text('${formatDomainDate(entry.dueDate, text)} · ${text.repeatLabel(entry.repeatRule)}'),
                  trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editMaintenance(entry)),
                ),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, HomeDetailResult(home: _home)),
            icon: const Icon(Icons.check),
            label: Text(text.saved),
          ),
        ],
      ),
    );
  }
}

class HomeAssetEditorPage extends StatefulWidget {
  const HomeAssetEditorPage({required this.homeId, this.asset, super.key});

  final String homeId;
  final HomeAsset? asset;

  @override
  State<HomeAssetEditorPage> createState() => _HomeAssetEditorPageState();
}

class _HomeAssetEditorPageState extends State<HomeAssetEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _room;
  late final TextEditingController _status;
  late final TextEditingController _cost;
  late final TextEditingController _notes;
  late String _kind;
  DateTime? _nextMaintenance;

  @override
  void initState() {
    super.initState();
    final asset = widget.asset;
    _name = TextEditingController(text: asset?.name);
    _room = TextEditingController(text: asset?.room);
    _status = TextEditingController(text: asset?.status);
    _cost = TextEditingController(text: asset?.cost?.toString());
    _notes = TextEditingController(text: asset?.notes);
    _kind = asset?.kind ?? 'appliance';
    _nextMaintenance = asset?.nextMaintenance;
  }

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _status.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final previous = widget.asset;
    Navigator.pop(
      context,
      HomeAsset(
        id: previous?.id ?? newDomainId('asset'),
        homeId: widget.homeId,
        kind: _kind,
        name: _name.text.trim(),
        room: _room.text.trim(),
        status: _status.text.trim(),
        nextMaintenance: _nextMaintenance,
        cost: double.tryParse(_cost.text.trim()),
        currency: previous?.currency ?? 'CNY',
        notes: _notes.text.trim(),
        imagePaths: previous?.imagePaths ?? const [],
        createdAt: previous?.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.homeAsset)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextFormField(controller: _name, decoration: InputDecoration(labelText: text.name), validator: (value) => requiredDomainText(value ?? '', text)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: text.kind),
              items: [
                DropdownMenuItem(value: 'room', child: Text(text.assetKindRoom)),
                DropdownMenuItem(value: 'appliance', child: Text(text.assetKindAppliance)),
                DropdownMenuItem(value: 'utility', child: Text(text.assetKindUtility)),
                DropdownMenuItem(value: 'document', child: Text(text.assetKindDocument)),
              ],
              onChanged: (value) => setState(() => _kind = value ?? 'appliance'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _room, decoration: InputDecoration(labelText: text.room)),
            const SizedBox(height: 12),
            TextFormField(controller: _status, decoration: InputDecoration(labelText: text.status)),
            const SizedBox(height: 12),
            _DateField(label: text.nextMaintenance, value: formatDomainDate(_nextMaintenance, text), onTap: () async {
              final date = await chooseDomainDate(context, _nextMaintenance);
              if (date != null && mounted) setState(() => _nextMaintenance = date);
            }, onClear: _nextMaintenance == null ? null : () => setState(() => _nextMaintenance = null)),
            const SizedBox(height: 12),
            TextFormField(controller: _cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: text.cost)),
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

class HomeMaintenanceEditorPage extends StatefulWidget {
  const HomeMaintenanceEditorPage({required this.homeId, this.entry, super.key});

  final String homeId;
  final HomeMaintenance? entry;

  @override
  State<HomeMaintenanceEditorPage> createState() => _HomeMaintenanceEditorPageState();
}

class _HomeMaintenanceEditorPageState extends State<HomeMaintenanceEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _cost;
  late final TextEditingController _notes;
  late String _repeatRule;
  DateTime? _dueDate;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _title = TextEditingController(text: entry?.title);
    _cost = TextEditingController(text: entry?.cost?.toString());
    _notes = TextEditingController(text: entry?.notes);
    _repeatRule = entry?.repeatRule ?? 'none';
    _dueDate = entry?.dueDate;
    _completed = entry?.completed ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final previous = widget.entry;
    Navigator.pop(
      context,
      HomeMaintenance(
        id: previous?.id ?? newDomainId('maintenance'),
        homeId: widget.homeId,
        title: _title.text.trim(),
        dueDate: _dueDate,
        repeatRule: _repeatRule,
        cost: double.tryParse(_cost.text.trim()),
        currency: previous?.currency ?? 'CNY',
        notes: _notes.text.trim(),
        completed: _completed,
        imagePaths: previous?.imagePaths ?? const [],
        createdAt: previous?.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = DomainPageText(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.maintenanceEntry)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextFormField(controller: _title, decoration: InputDecoration(labelText: text.name), validator: (value) => requiredDomainText(value ?? '', text)),
            const SizedBox(height: 12),
            _DateField(label: text.date, value: formatDomainDate(_dueDate, text), onTap: () async {
              final date = await chooseDomainDate(context, _dueDate);
              if (date != null && mounted) setState(() => _dueDate = date);
            }, onClear: _dueDate == null ? null : () => setState(() => _dueDate = null)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _repeatRule,
              decoration: InputDecoration(labelText: text.repeat),
              items: ['none', 'daily:1', 'weekly:1', 'monthly:1'].map((value) => DropdownMenuItem(value: value, child: Text(text.repeatLabel(value)))).toList(),
              onChanged: (value) => setState(() => _repeatRule = value ?? 'none'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: text.cost)),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(title: Text(text.status), value: _completed, onChanged: (value) => setState(() => _completed = value)),
            TextFormField(controller: _notes, maxLines: 4, decoration: InputDecoration(labelText: text.notes)),
            const SizedBox(height: 28),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: Text(text.save)),
          ],
        ),
      ),
    );
  }
}

HomeRecord _withHomeAssets(HomeRecord home, List<HomeAsset> assets) => HomeRecord(
      id: home.id,
      name: home.name,
      kind: home.kind,
      room: home.room,
      status: home.status,
      nextMaintenance: home.nextMaintenance,
      cost: home.cost,
      currency: home.currency,
      notes: home.notes,
      imagePaths: home.imagePaths,
      attachmentPaths: home.attachmentPaths,
      assets: assets,
      maintenanceEntries: home.maintenanceEntries,
      createdAt: home.createdAt,
    );

HomeRecord _withHomeMaintenance(HomeRecord home, List<HomeMaintenance> entries) => HomeRecord(
      id: home.id,
      name: home.name,
      kind: home.kind,
      room: home.room,
      status: home.status,
      nextMaintenance: home.nextMaintenance,
      cost: home.cost,
      currency: home.currency,
      notes: home.notes,
      imagePaths: home.imagePaths,
      attachmentPaths: home.attachmentPaths,
      assets: home.assets,
      maintenanceEntries: entries,
      createdAt: home.createdAt,
    );

class _EmptyDomainState extends StatelessWidget {
  const _EmptyDomainState({required this.icon, required this.title, required this.description, required this.actionLabel, required this.onAction});

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(description, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add), label: Text(actionLabel)),
            ],
          ),
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.icon, required this.title, required this.rows});

  final IconData icon;
  final String title;
  final List<_SummaryRow> rows;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(icon), const SizedBox(width: 10), Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium))]),
            if (rows.isNotEmpty) const Divider(height: 24),
            ...rows.map((row) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 120, child: Text(row.label)), const SizedBox(width: 12), Expanded(child: Text(row.value))]),
                )),
          ]),
        ),
      );
}

class _SummaryRow {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.actionLabel, required this.onAction});

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Row(children: [Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)), TextButton.icon(onPressed: onAction, icon: const Icon(Icons.add, size: 18), label: Text(actionLabel))]);
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Text(text)));
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap, this.onClear});

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => TextFormField(
        key: ValueKey('$label$value'),
        readOnly: true,
        onTap: onTap,
        initialValue: value,
        decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.calendar_today_outlined), suffixIcon: onClear == null ? null : IconButton(onPressed: onClear, icon: const Icon(Icons.clear)),),
      );
}
