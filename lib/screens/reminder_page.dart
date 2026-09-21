import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/item_insights.dart';

class ReminderPage extends StatelessWidget {
  const ReminderPage({required this.items, required this.onOpenItem, super.key});

  final List<LifeItem> items;
  final ValueChanged<LifeItem> onOpenItem;

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final reminders = ItemInsights.reminders(items);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(text.reminderSubtitle, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 20),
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
                title: Text(reminder.item.name),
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
