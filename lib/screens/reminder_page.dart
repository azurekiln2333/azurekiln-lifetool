import 'package:flutter/material.dart';

import '../data/workspace_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../models/life_workspace.dart';
import '../services/life_assistant_insights.dart';
import '../services/item_insights.dart';
import 'task_page.dart';

class ReminderPage extends StatelessWidget {
  const ReminderPage({
    required this.items,
    required this.onOpenItem,
    this.workspace,
    this.repository,
    this.onOpenDomain,
    this.onAssistantAction,
    super.key,
  });

  final List<LifeItem> items;
  final ValueChanged<LifeItem> onOpenItem;
  final LifeWorkspace? workspace;
  final WorkspaceRepository? repository;
  final ValueChanged<String>? onOpenDomain;
  final ValueChanged<AssistantCard>? onAssistantAction;

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final reminders = ItemInsights.reminders(items);
    final cards = workspace == null
        ? const <AssistantCard>[]
        : LifeAssistantInsights.cards(workspace!, limit: 30);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(text.reminderSubtitle, style: Theme.of(context).textTheme.bodyLarge),
            ),
            if (repository != null)
              IconButton(
                tooltip: text.tasks,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TaskPage(repository: repository!)),
                ),
                icon: const Icon(Icons.task_alt_outlined),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (cards.isNotEmpty) ...[
          Text(text.todayFocus, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          ...cards.map(
            (card) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(_icon(card.kind)),
                title: Text(card.title),
                subtitle: Text('${_actionText(text, card)}  ${_date(card.dueDate)}'),
                trailing: IconButton(
                  tooltip: _actionText(text, card),
                  onPressed: onAssistantAction == null
                      ? null
                      : () => onAssistantAction!(card),
                  icon: Icon(_actionIcon(card)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Text(text.legacyReminders, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        if (reminders.isEmpty)
          _EmptyReminder(text: text)
        else
          ...reminders.map(
            (reminder) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: reminder.overdue
                      ? Theme.of(context).colorScheme.errorContainer
                      : Theme.of(context).colorScheme.primaryContainer,
                  child: Icon(
                    reminder.kind == ReminderKind.expiry
                        ? Icons.event_busy_outlined
                        : Icons.build_circle_outlined,
                  ),
                ),
                title: Text(
                  reminder.item.name.trim().isEmpty
                      ? text.unnamedItem
                      : reminder.item.name,
                ),
                subtitle: Text(
                  '${reminder.kind == ReminderKind.expiry ? text.expiryReminder : text.warrantyReminder}  ${_date(reminder.date)}',
                ),
                trailing: reminder.overdue
                    ? Text(
                        text.overdue,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: () => onOpenItem(reminder.item),
              ),
            ),
          ),
      ],
    );
  }

  IconData _icon(AssistantCardKind kind) => switch (kind) {
    AssistantCardKind.task => Icons.task_alt_outlined,
    AssistantCardKind.vehicleService => Icons.build_circle_outlined,
    AssistantCardKind.vehicleDocument => Icons.badge_outlined,
    AssistantCardKind.homeMaintenance => Icons.home_repair_service_outlined,
    AssistantCardKind.plantWater => Icons.water_drop_outlined,
    AssistantCardKind.plantFertilize => Icons.grass_outlined,
  };

  IconData _actionIcon(AssistantCard card) => switch (card.action) {
    'complete' => Icons.check,
    'water' => Icons.water_drop_outlined,
    'fertilize' => Icons.grass_outlined,
    _ => Icons.open_in_new_outlined,
  };

  String _actionText(AppLocalizations text, AssistantCard card) => switch (card.action) {
    'complete' => text.completeTask,
    'water' => text.waterPlant,
    'fertilize' => text.fertilizePlant,
    _ => text.open,
  };
}

class _EmptyReminder extends StatelessWidget {
  const _EmptyReminder({required this.text});

  final AppLocalizations text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Icon(
                Icons.notifications_none_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(text.noReminders),
            ],
          ),
        ),
      );
}
