import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/life_workspace.dart';

class TaskPage extends StatefulWidget {
  const TaskPage({
    required this.repository,
    this.initialDomain,
    this.initialLinkedId,
    super.key,
  });

  final WorkspaceRepository repository;
  final String? initialDomain;
  final String? initialLinkedId;

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  List<LifeTask> _tasks = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final workspace = await widget.repository.loadWorkspace();
    if (!mounted) return;
    setState(() {
      _tasks = [...workspace.tasks]..sort(_sortTasks);
      _loading = false;
    });
  }

  int _sortTasks(LifeTask left, LifeTask right) {
    if (left.completed != right.completed) return left.completed ? 1 : -1;
    if (left.dueDate == null && right.dueDate == null) return 0;
    if (left.dueDate == null) return 1;
    if (right.dueDate == null) return -1;
    return left.dueDate!.compareTo(right.dueDate!);
  }

  Future<void> _saveTask(LifeTask task) async {
    final workspace = await widget.repository.loadWorkspace();
    final tasks = [...workspace.tasks];
    final index = tasks.indexWhere((entry) => entry.id == task.id);
    if (index == -1) {
      tasks.insert(0, task);
    } else {
      tasks[index] = task;
    }
    await widget.repository.saveWorkspace(workspace.copyWith(tasks: tasks));
    await _load();
  }

  Future<void> _edit([LifeTask? task]) async {
    final result = await Navigator.of(context).push<LifeTask>(
      MaterialPageRoute(
        builder: (_) => TaskEditorPage(
          task: task,
          initialDomain: widget.initialDomain,
          initialLinkedId: widget.initialLinkedId,
        ),
      ),
    );
    if (result != null) await _saveTask(result);
  }

  Future<void> _toggle(LifeTask task) async {
    final repeat = RepeatRule.parse(task.repeatRule);
    final nextDue = !task.completed && repeat != RepeatRule.none && task.dueDate != null
        ? repeat.advance(task.dueDate!)
        : task.dueDate;
    await _saveTask(
      LifeTask(
        id: task.id,
        title: task.title,
        domain: task.domain,
        linkedId: task.linkedId,
        dueDate: nextDue,
        repeatRule: task.repeatRule,
        priority: task.priority,
        completed: !task.completed && repeat == RepeatRule.none
            ? true
            : task.completed,
        notes: task.notes,
        imagePaths: task.imagePaths,
        createdAt: task.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.taskPageTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(text.addTask),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tasks.isEmpty
              ? _TaskEmptyState(onAdd: _edit)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                  itemCount: _tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final task = _tasks[index];
                    final due = task.dueDate == null
                        ? text.noDueDate
                        : _date(task.dueDate!);
                    return Card(
                      child: ListTile(
                        leading: Checkbox(
                          value: task.completed,
                          onChanged: (_) => _toggle(task),
                        ),
                        title: Text(
                          task.title,
                          style: task.completed
                              ? const TextStyle(decoration: TextDecoration.lineThrough)
                              : null,
                        ),
                        subtitle: Text('${text.domainLabel(task.domain)} · $due'),
                        trailing: IconButton(
                          tooltip: text.edit,
                          onPressed: () => _edit(task),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        onTap: () => _edit(task),
                      ),
                    );
                  },
                ),
    );
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class TaskEditorPage extends StatefulWidget {
  const TaskEditorPage({
    this.task,
    this.initialDomain,
    this.initialLinkedId,
    super.key,
  });

  final LifeTask? task;
  final String? initialDomain;
  final String? initialLinkedId;

  @override
  State<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends State<TaskEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController =
      TextEditingController(text: widget.task?.title);
  late final TextEditingController _notesController =
      TextEditingController(text: widget.task?.notes);
  late String _domain = widget.task?.domain ?? widget.initialDomain ?? 'general';
  late String _repeatRule = widget.task?.repeatRule ?? 'none';
  late int _priority = widget.task?.priority ?? 0;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    _dueDate = widget.task?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDate: _dueDate ?? DateTime.now(),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now().toUtc();
    Navigator.of(context).pop(
      LifeTask(
        id: widget.task?.id ?? 'task-${now.microsecondsSinceEpoch}',
        title: _titleController.text.trim(),
        domain: _domain,
        linkedId: widget.task?.linkedId ?? widget.initialLinkedId,
        dueDate: _dueDate,
        repeatRule: _repeatRule,
        priority: _priority,
        completed: widget.task?.completed ?? false,
        notes: _notesController.text.trim(),
        imagePaths: widget.task?.imagePaths ?? const [],
        createdAt: widget.task?.createdAt ?? now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? text.addTask : text.editTask)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(labelText: text.taskTitle),
              validator: (value) => value == null || value.trim().isEmpty
                  ? text.requiredTaskTitle
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _domain,
              decoration: InputDecoration(labelText: text.taskDomain),
              items: ['general', 'home', 'vehicle', 'plant', 'item']
                  .map((value) => DropdownMenuItem(value: value, child: Text(text.domainLabel(value))))
                  .toList(),
              onChanged: (value) => setState(() => _domain = value ?? _domain),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(text.taskDueDate),
              subtitle: Text(_dueDate == null ? text.noDueDate : _date(_dueDate!)),
              trailing: IconButton(
                tooltip: text.selectDate,
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: _repeatRule,
              decoration: InputDecoration(labelText: text.taskRepeat),
              items: ['none', 'daily:1', 'weekly:1', 'monthly:1', 'yearly:1']
                  .map((value) => DropdownMenuItem(value: value, child: Text(text.repeatLabel(value))))
                  .toList(),
              onChanged: (value) => setState(() => _repeatRule = value ?? _repeatRule),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _priority,
              decoration: InputDecoration(labelText: text.taskPriority),
              items: [0, 1, 2]
                  .map((value) => DropdownMenuItem(value: value, child: Text(text.priorityLabel(value))))
                  .toList(),
              onChanged: (value) => setState(() => _priority = value ?? _priority),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(labelText: text.taskNotes),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('task-editor-save'),
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(text.save),
            ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class _TaskEmptyState extends StatelessWidget {
  const _TaskEmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.task_alt_outlined, size: 64),
            const SizedBox(height: 16),
            Text(text.noTasks),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(text.addTask)),
          ],
        ),
      ),
    );
  }
}
