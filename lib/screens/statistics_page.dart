import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/item_insights.dart';

class StatisticsPage extends StatelessWidget {
  const StatisticsPage({required this.items, super.key});

  final List<LifeItem> items;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final activeItems = items.where((item) => !item.archived).toList();
    final locations = ItemInsights.locationCounts(activeItems);
    final reminders = ItemInsights.reminders(activeItems);
    return Scaffold(
      appBar: AppBar(title: Text(text.statisticsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.65,
            children: [
              _MetricCard(label: text.allItems, value: '${activeItems.length}'),
              _MetricCard(
                label: text.favorite,
                value: '${activeItems.where((item) => item.favorite).length}',
              ),
              _MetricCard(
                label: text.attachmentCount,
                value: '${ItemInsights.attachmentCount(activeItems)}',
              ),
              _MetricCard(label: text.remindersTitle, value: '${reminders.length}'),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text(text.totalValue),
              trailing: Text('${text.currencySymbol} ${ItemInsights.totalValue(activeItems).toStringAsFixed(2)}'),
            ),
          ),
          const SizedBox(height: 12),
          Text(text.locationStatistics, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (locations.isEmpty)
            Card(child: ListTile(title: Text(text.noLocationData)))
          else
            ...locations.entries.map(
              (entry) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(entry.key),
                  trailing: Text(text.categoryCount(entry.value)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
        ),
      );
}
