import '../models/life_item.dart';

enum ReminderKind { expiry, warranty }

enum ItemSortMode { updated, name, price, reminder }

class ItemReminder {
  const ItemReminder({
    required this.item,
    required this.kind,
    required this.date,
    required this.now,
  });

  final LifeItem item;
  final ReminderKind kind;
  final DateTime date;
  final DateTime now;

  bool get overdue => date.isBefore(now);
}

class ItemInsights {
  const ItemInsights._();

  static List<ItemReminder> reminders(
    Iterable<LifeItem> items, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final result = <ItemReminder>[];
    for (final item in items) {
      if (item.archived) continue;
      final window = Duration(days: item.reminderDays.clamp(0, 3650));
      final latest = current.add(window);
      final expiry = item.expiryDate ?? _detailDate(item, 'expiryDate');
      if (expiry != null && !expiry.isAfter(latest)) {
        result.add(
          ItemReminder(
            item: item,
            kind: ReminderKind.expiry,
            date: expiry,
            now: current,
          ),
        );
      }
      final warranty = item.warrantyDate ?? _detailDate(item, 'warrantyDate');
      if (warranty != null && !warranty.isAfter(latest)) {
        result.add(
          ItemReminder(
            item: item,
            kind: ReminderKind.warranty,
            date: warranty,
            now: current,
          ),
        );
      }
    }
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  static double totalValue(Iterable<LifeItem> items) => items.fold<double>(
        0,
        (total, item) => total + (item.purchasePrice ?? 0),
      );

  static int attachmentCount(Iterable<LifeItem> items) => items.fold<int>(
        0,
        (total, item) => total +
            item.imagePaths.length +
            item.detailImagePaths.values.fold<int>(
              0,
              (sum, paths) => sum + paths.length,
            ) +
            item.attachmentPaths.values.fold<int>(
              0,
              (sum, paths) => sum + paths.length,
            ),
      );

  static Map<String, int> locationCounts(Iterable<LifeItem> items) {
    final counts = <String, int>{};
    for (final item in items) {
      final location = item.location.trim();
      if (location.isEmpty) continue;
      counts[location] = (counts[location] ?? 0) + 1;
    }
    return counts;
  }

  static DateTime? _detailDate(LifeItem item, String key) =>
      DateTime.tryParse(item.details[key] ?? '');
}
