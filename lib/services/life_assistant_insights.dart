import '../models/life_workspace.dart';

enum AssistantCardKind {
  task,
  vehicleService,
  vehicleDocument,
  homeMaintenance,
  plantWater,
  plantFertilize,
}

class AssistantCard {
  const AssistantCard({
    required this.kind,
    required this.title,
    required this.linkedId,
    required this.dueDate,
    this.recordId,
    this.action = 'open',
    this.priority = 0,
  });

  final AssistantCardKind kind;
  final String title;
  final String linkedId;
  final String? recordId;
  final DateTime dueDate;
  final String action;
  final int priority;

  bool get overdue => dueDate.isBefore(DateTime.now());

  AssistantCard copyWithAction(String value) => AssistantCard(
        kind: kind,
        title: title,
        linkedId: linkedId,
        recordId: recordId,
        dueDate: dueDate,
        action: value,
        priority: priority,
      );
}

class LifeAssistantInsights {
  const LifeAssistantInsights._();

  static List<AssistantCard> cards(
    LifeWorkspace workspace, {
    DateTime? now,
    int limit = 20,
  }) {
    final current = now ?? DateTime.now();
    final result = <AssistantCard>[];
    for (final task in workspace.tasks) {
      if (task.completed || task.dueDate == null) continue;
      result.add(
        AssistantCard(
          kind: AssistantCardKind.task,
          title: task.title,
          linkedId: task.linkedId ?? task.id,
          recordId: task.id,
          dueDate: task.dueDate!,
          action: 'complete',
          priority: task.priority,
        ),
      );
    }
    for (final vehicle in workspace.vehicles) {
      if (vehicle.insuranceDate != null) {
        result.add(
          AssistantCard(
            kind: AssistantCardKind.vehicleDocument,
            title: vehicle.name,
            linkedId: vehicle.id,
            dueDate: vehicle.insuranceDate!,
            action: 'open',
          ),
        );
      }
      if (vehicle.inspectionDate != null) {
        result.add(
          AssistantCard(
            kind: AssistantCardKind.vehicleDocument,
            title: vehicle.name,
            linkedId: vehicle.id,
            dueDate: vehicle.inspectionDate!,
            action: 'open',
          ),
        );
      }
      for (final entry in vehicle.maintenanceEntries) {
        if (entry.nextDueDate == null || entry.nextDueDate!.isAfter(current.add(const Duration(days: 3650)))) {
          continue;
        }
        result.add(
          AssistantCard(
            kind: AssistantCardKind.vehicleService,
            title: entry.title,
            linkedId: vehicle.id,
            dueDate: entry.nextDueDate!,
            action: 'addMaintenance',
          ),
        );
      }
    }
    for (final home in workspace.homes) {
      if (home.nextMaintenance != null) {
        result.add(
          AssistantCard(
            kind: AssistantCardKind.homeMaintenance,
            title: home.name,
            linkedId: home.id,
            dueDate: home.nextMaintenance!,
            action: 'open',
          ),
        );
      }
      for (final entry in home.maintenanceEntries) {
        if (entry.completed || entry.dueDate == null) continue;
        result.add(
          AssistantCard(
            kind: AssistantCardKind.homeMaintenance,
            title: entry.title,
            linkedId: home.id,
            dueDate: entry.dueDate!,
            action: entry.repeatRule == 'none' ? 'open' : 'complete',
          ),
        );
      }
    }
    for (final plant in workspace.plants) {
      final waterDue = _nextCare(plant.lastWatered, plant.wateringIntervalDays);
      if (waterDue != null) {
        result.add(
          AssistantCard(
            kind: AssistantCardKind.plantWater,
            title: plant.name,
            linkedId: plant.id,
            dueDate: waterDue,
            action: 'water',
          ),
        );
      }
      final fertilizeDue = _nextCare(
        plant.lastFertilized,
        plant.fertilizingIntervalDays,
      );
      if (fertilizeDue != null) {
        result.add(
          AssistantCard(
            kind: AssistantCardKind.plantFertilize,
            title: plant.name,
            linkedId: plant.id,
            dueDate: fertilizeDue,
            action: 'fertilize',
          ),
        );
      }
    }
    result.sort((a, b) {
      final overdueCompare = (_isOverdue(b.dueDate, current) ? 1 : 0)
          .compareTo(_isOverdue(a.dueDate, current) ? 1 : 0);
      if (overdueCompare != 0) return overdueCompare;
      final priorityCompare = b.priority.compareTo(a.priority);
      if (priorityCompare != 0) return priorityCompare;
      return a.dueDate.compareTo(b.dueDate);
    });
    return result.take(limit).toList();
  }

  static DateTime? _nextCare(DateTime? last, int? intervalDays) {
    if (intervalDays == null || intervalDays <= 0) return null;
    return (last ?? DateTime.now()).add(Duration(days: intervalDays));
  }

  static bool _isOverdue(DateTime date, DateTime now) => date.isBefore(now);

  static int recordCount(LifeWorkspace workspace) =>
      workspace.items.length +
      workspace.homes.length +
      workspace.vehicles.length +
      workspace.plants.length +
      workspace.tasks.length;

  static double vehicleCost(Vehicle vehicle) {
    double sum = 0;
    for (final entry in vehicle.fuelEntries) {
      sum += entry.amount ?? 0;
    }
    for (final entry in vehicle.chargeEntries) {
      sum += entry.amount ?? 0;
    }
    for (final entry in vehicle.maintenanceEntries) {
      sum += entry.amount ?? 0;
    }
    for (final entry in vehicle.expenseEntries) {
      sum += entry.amount;
    }
    return sum;
  }
}
