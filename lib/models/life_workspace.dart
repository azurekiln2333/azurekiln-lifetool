import 'dart:math' as math;

import 'life_item.dart';

const lifeWorkspaceFormat = 'lifetool-workspace';
const lifeWorkspaceVersion = 1;

String _requiredId(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Invalid record field: $field');
  }
  return value;
}

String _string(Object? value) => value is String ? value : '';

DateTime _date(Object? value, String field, {DateTime? fallback}) {
  if (value == null || value == '') return fallback ?? DateTime.now();
  if (value is! String) throw FormatException('Invalid date field: $field');
  return DateTime.tryParse(value) ??
      (throw FormatException('Invalid date field: $field'));
}

DateTime? _optionalDate(Object? value, String field) {
  if (value == null || value == '') return null;
  return _date(value, field);
}

double? _amount(Object? value) => value is num ? value.toDouble() : null;

int? _integer(Object? value) => value is num ? value.toInt() : null;

List<String> _paths(Object? value) => value is List
    ? value.whereType<String>().where(_isSafePath).toList()
    : <String>[];

Map<String, List<String>> _pathMap(Object? value) {
  final result = <String, List<String>>{};
  if (value is! Map) return result;
  for (final entry in value.entries) {
    if (entry.key is! String) continue;
    final values = _paths(entry.value);
    if (values.isNotEmpty) result[entry.key as String] = values;
  }
  return result;
}

bool _isSafePath(String value) =>
    value.isNotEmpty &&
    !value.startsWith('/') &&
    !value.contains('\\') &&
    !value.split('/').contains('..');

List<Map<String, dynamic>> _jsonList<T>(Iterable<T> values, Map<String, dynamic> Function(T) encode) =>
    values.map(encode).toList();

List<T> _decodeList<T>(Object? raw, T Function(Map<String, dynamic>) decode) {
  if (raw is! List) return <T>[];
  final result = <T>[];
  final ids = <String>{};
  for (final value in raw) {
    if (value is! Map) continue;
    try {
      final decoded = decode(Map<String, dynamic>.from(value));
      final id = (decoded as dynamic).id as String;
      if (!ids.add(id)) throw FormatException('Duplicate record id: $id');
      result.add(decoded);
    } on FormatException catch (error) {
      if (error.message.toString().startsWith('Duplicate record id:')) rethrow;
      // Optional domain records must not prevent valid collections from loading.
    }
  }
  return result;
}

class RepeatRule {
  const RepeatRule._(this.unit, this.interval);

  final String unit;
  final int interval;

  static const none = RepeatRule._('none', 0);

  factory RepeatRule.parse(String value) {
    if (value == 'none') return none;
    final match = RegExp(r'^(daily|weekly|monthly|yearly):([1-9][0-9]*)$')
        .firstMatch(value);
    if (match == null) throw const FormatException('Invalid repeat rule');
    return RepeatRule._(match.group(1)!, int.parse(match.group(2)!));
  }

  String get value => unit == 'none' ? 'none' : '$unit:$interval';

  DateTime advance(DateTime date) => switch (unit) {
    'none' => date,
    'daily' => date.add(Duration(days: interval)),
    'weekly' => date.add(Duration(days: 7 * interval)),
    'monthly' => _addMonths(date, interval),
    'yearly' => _addYears(date, interval),
    _ => date,
  };

  static DateTime _addMonths(DateTime date, int months) {
    final monthIndex = date.month - 1 + months;
    final year = date.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final day = math.min(date.day, _daysInMonth(year, month));
    return DateTime(year, month, day, date.hour, date.minute, date.second,
        date.millisecond, date.microsecond);
  }

  static DateTime _addYears(DateTime date, int years) {
    final year = date.year + years;
    final day = math.min(date.day, _daysInMonth(year, date.month));
    return DateTime(year, date.month, day, date.hour, date.minute, date.second,
        date.millisecond, date.microsecond);
  }

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;
}

class HomeAsset {
  HomeAsset({
    required this.id,
    required this.homeId,
    required this.name,
    this.kind = 'appliance',
    this.room = '',
    this.status = '',
    this.nextMaintenance,
    this.cost,
    this.currency = 'CNY',
    this.notes = '',
    this.imagePaths = const [],
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String homeId;
  final String kind;
  final String name;
  final String room;
  final String status;
  final DateTime? nextMaintenance;
  final double? cost;
  final String currency;
  final String notes;
  final List<String> imagePaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'homeId': homeId,
    'kind': kind,
    'name': name,
    'room': room,
    'status': status,
    'nextMaintenance': nextMaintenance?.toIso8601String(),
    'cost': cost,
    'currency': currency,
    'notes': notes,
    'imagePaths': imagePaths,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory HomeAsset.fromJson(Map<String, dynamic> json) => HomeAsset(
    id: _requiredId(json['id'], 'id'),
    homeId: _requiredId(json['homeId'], 'homeId'),
    kind: _string(json['kind']).isEmpty ? 'appliance' : _string(json['kind']),
    name: _requiredId(json['name'], 'name'),
    room: _string(json['room']),
    status: _string(json['status']),
    nextMaintenance: _optionalDate(json['nextMaintenance'], 'nextMaintenance'),
    cost: _amount(json['cost']),
    currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    notes: _string(json['notes']),
    imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'),
    updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class HomeMaintenance {
  HomeMaintenance({
    required this.id,
    required this.homeId,
    required this.title,
    this.dueDate,
    this.repeatRule = 'none',
    this.cost,
    this.currency = 'CNY',
    this.notes = '',
    this.completed = false,
    this.imagePaths = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String homeId;
  final String title;
  final DateTime? dueDate;
  final String repeatRule;
  final double? cost;
  final String currency;
  final String notes;
  final bool completed;
  final List<String> imagePaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'homeId': homeId,
    'title': title,
    'dueDate': dueDate?.toIso8601String(),
    'repeatRule': repeatRule,
    'cost': cost,
    'currency': currency,
    'notes': notes,
    'completed': completed,
    'imagePaths': imagePaths,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory HomeMaintenance.fromJson(Map<String, dynamic> json) => HomeMaintenance(
    id: _requiredId(json['id'], 'id'),
    homeId: _requiredId(json['homeId'], 'homeId'),
    title: _requiredId(json['title'], 'title'),
    dueDate: _optionalDate(json['dueDate'], 'dueDate'),
    repeatRule: _validatedRepeatRule(json['repeatRule']),
    cost: _amount(json['cost']),
    currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    notes: _string(json['notes']),
    completed: json['completed'] == true,
    imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'),
    updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class HomeRecord {
  HomeRecord({
    required this.id,
    required this.name,
    this.kind = 'home',
    this.room = '',
    this.status = '',
    this.nextMaintenance,
    this.cost,
    this.currency = 'CNY',
    this.notes = '',
    this.imagePaths = const [],
    this.attachmentPaths = const {},
    this.assets = const [],
    this.maintenanceEntries = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String name;
  final String kind;
  final String room;
  final String status;
  final DateTime? nextMaintenance;
  final double? cost;
  final String currency;
  final String notes;
  final List<String> imagePaths;
  final Map<String, List<String>> attachmentPaths;
  final List<HomeAsset> assets;
  final List<HomeMaintenance> maintenanceEntries;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    'room': room,
    'status': status,
    'nextMaintenance': nextMaintenance?.toIso8601String(),
    'cost': cost,
    'currency': currency,
    'notes': notes,
    'imagePaths': imagePaths,
    'attachmentPaths': attachmentPaths,
    'assets': _jsonList(assets, (value) => value.toJson()),
    'maintenanceEntries': _jsonList(maintenanceEntries, (value) => value.toJson()),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory HomeRecord.fromJson(Map<String, dynamic> json) => HomeRecord(
    id: _requiredId(json['id'], 'id'),
    name: _requiredId(json['name'], 'name'),
    kind: _string(json['kind']).isEmpty ? 'home' : _string(json['kind']),
    room: _string(json['room']),
    status: _string(json['status']),
    nextMaintenance: _optionalDate(json['nextMaintenance'], 'nextMaintenance'),
    cost: _amount(json['cost']),
    currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    notes: _string(json['notes']),
    imagePaths: _paths(json['imagePaths']),
    attachmentPaths: _pathMap(json['attachmentPaths']),
    assets: _decodeList(json['assets'], HomeAsset.fromJson),
    maintenanceEntries: _decodeList(json['maintenanceEntries'], HomeMaintenance.fromJson),
    createdAt: _date(json['createdAt'], 'createdAt'),
    updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleFuelEntry {
  VehicleFuelEntry({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.odometerKm,
    this.quantity,
    this.unit = 'L',
    this.amount,
    this.currency = 'CNY',
    this.station = '',
    this.notes = '',
    this.imagePaths = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String vehicleId;
  final DateTime date;
  final double? odometerKm;
  final double? quantity;
  final String unit;
  final double? amount;
  final String currency;
  final String station;
  final String notes;
  final List<String> imagePaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'date': date.toIso8601String(),
    'odometerKm': odometerKm, 'quantity': quantity, 'unit': unit,
    'amount': amount, 'currency': currency, 'station': station, 'notes': notes,
    'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleFuelEntry.fromJson(Map<String, dynamic> json) => VehicleFuelEntry(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'),
    date: _date(json['date'], 'date'), odometerKm: _amount(json['odometerKm']),
    quantity: _amount(json['quantity']), unit: _string(json['unit']).isEmpty ? 'L' : _string(json['unit']),
    amount: _amount(json['amount']), currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    station: _string(json['station']), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleChargeEntry {
  VehicleChargeEntry({
    required this.id, required this.vehicleId, required this.date,
    this.odometerKm, this.energyKwh, this.amount, this.currency = 'CNY',
    this.provider = '', this.durationMinutes, this.notes = '', this.imagePaths = const [],
    DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String vehicleId; final DateTime date; final double? odometerKm;
  final double? energyKwh; final double? amount; final String currency; final String provider;
  final int? durationMinutes; final String notes; final List<String> imagePaths;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'date': date.toIso8601String(), 'odometerKm': odometerKm,
    'energyKwh': energyKwh, 'amount': amount, 'currency': currency, 'provider': provider,
    'durationMinutes': durationMinutes, 'notes': notes, 'imagePaths': imagePaths,
    'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleChargeEntry.fromJson(Map<String, dynamic> json) => VehicleChargeEntry(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'),
    date: _date(json['date'], 'date'), odometerKm: _amount(json['odometerKm']), energyKwh: _amount(json['energyKwh']),
    amount: _amount(json['amount']), currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    provider: _string(json['provider']), durationMinutes: _integer(json['durationMinutes']), notes: _string(json['notes']),
    imagePaths: _paths(json['imagePaths']), createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleMaintenanceEntry {
  VehicleMaintenanceEntry({
    required this.id, required this.vehicleId, required this.title, required this.date,
    this.odometerKm, this.nextDueDate, this.nextDueOdometerKm, this.amount, this.currency = 'CNY',
    this.provider = '', this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String vehicleId; final String title; final DateTime date; final double? odometerKm;
  final DateTime? nextDueDate; final double? nextDueOdometerKm; final double? amount; final String currency;
  final String provider; final String notes; final List<String> imagePaths; final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'title': title, 'date': date.toIso8601String(), 'odometerKm': odometerKm,
    'nextDueDate': nextDueDate?.toIso8601String(), 'nextDueOdometerKm': nextDueOdometerKm, 'amount': amount,
    'currency': currency, 'provider': provider, 'notes': notes, 'imagePaths': imagePaths,
    'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleMaintenanceEntry.fromJson(Map<String, dynamic> json) => VehicleMaintenanceEntry(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'), title: _requiredId(json['title'], 'title'),
    date: _date(json['date'], 'date'), odometerKm: _amount(json['odometerKm']), nextDueDate: _optionalDate(json['nextDueDate'], 'nextDueDate'),
    nextDueOdometerKm: _amount(json['nextDueOdometerKm']), amount: _amount(json['amount']), currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']),
    provider: _string(json['provider']), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleParkingEntry {
  VehicleParkingEntry({
    required this.id, required this.vehicleId, required this.startAt, this.endAt, this.location = '',
    this.amount, this.currency = 'CNY', this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String vehicleId; final DateTime startAt; final DateTime? endAt; final String location;
  final double? amount; final String currency; final String notes; final List<String> imagePaths;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'startAt': startAt.toIso8601String(), 'endAt': endAt?.toIso8601String(),
    'location': location, 'amount': amount, 'currency': currency, 'notes': notes, 'imagePaths': imagePaths,
    'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleParkingEntry.fromJson(Map<String, dynamic> json) => VehicleParkingEntry(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'), startAt: _date(json['startAt'], 'startAt'),
    endAt: _optionalDate(json['endAt'], 'endAt'), location: _string(json['location']), amount: _amount(json['amount']),
    currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleExpenseEntry {
  VehicleExpenseEntry({
    required this.id, required this.vehicleId, required this.date, this.category = 'other', required this.amount,
    this.currency = 'CNY', this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String vehicleId; final DateTime date; final String category; final double amount;
  final String currency; final String notes; final List<String> imagePaths; final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'date': date.toIso8601String(), 'category': category, 'amount': amount,
    'currency': currency, 'notes': notes, 'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleExpenseEntry.fromJson(Map<String, dynamic> json) => VehicleExpenseEntry(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'), date: _date(json['date'], 'date'),
    category: _string(json['category']).isEmpty ? 'other' : _string(json['category']), amount: _amount(json['amount']) ?? (throw const FormatException('Invalid amount field: amount')),
    currency: _string(json['currency']).isEmpty ? 'CNY' : _string(json['currency']), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class VehicleDocument {
  VehicleDocument({
    required this.id, required this.vehicleId, this.kind = 'other', this.expiryDate, this.notes = '',
    this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String vehicleId; final String kind; final DateTime? expiryDate; final String notes;
  final List<String> imagePaths; final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'vehicleId': vehicleId, 'kind': kind, 'expiryDate': expiryDate?.toIso8601String(), 'notes': notes,
    'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory VehicleDocument.fromJson(Map<String, dynamic> json) => VehicleDocument(
    id: _requiredId(json['id'], 'id'), vehicleId: _requiredId(json['vehicleId'], 'vehicleId'), kind: _string(json['kind']).isEmpty ? 'other' : _string(json['kind']),
    expiryDate: _optionalDate(json['expiryDate'], 'expiryDate'), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class Vehicle {
  Vehicle({
    required this.id, required this.name, this.make = '', this.model = '', this.plate = '', this.vin = '', this.odometer,
    this.energyType = 'fuel', this.purchaseDate, this.insuranceDate, this.inspectionDate, this.notes = '', this.imagePaths = const [],
    this.attachmentPaths = const {}, this.fuelEntries = const [], this.chargeEntries = const [], this.maintenanceEntries = const [],
    this.parkingEntries = const [], this.expenseEntries = const [], this.documents = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String name; final String make; final String model; final String plate; final String vin;
  final double? odometer; final String energyType; final DateTime? purchaseDate; final DateTime? insuranceDate; final DateTime? inspectionDate;
  final String notes; final List<String> imagePaths; final Map<String, List<String>> attachmentPaths;
  final List<VehicleFuelEntry> fuelEntries; final List<VehicleChargeEntry> chargeEntries;
  final List<VehicleMaintenanceEntry> maintenanceEntries; final List<VehicleParkingEntry> parkingEntries;
  final List<VehicleExpenseEntry> expenseEntries; final List<VehicleDocument> documents;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'make': make, 'model': model, 'plate': plate, 'vin': vin, 'odometer': odometer,
    'energyType': energyType, 'purchaseDate': purchaseDate?.toIso8601String(), 'insuranceDate': insuranceDate?.toIso8601String(),
    'inspectionDate': inspectionDate?.toIso8601String(), 'notes': notes, 'imagePaths': imagePaths, 'attachmentPaths': attachmentPaths,
    'fuelEntries': _jsonList(fuelEntries, (value) => value.toJson()), 'chargeEntries': _jsonList(chargeEntries, (value) => value.toJson()),
    'maintenanceEntries': _jsonList(maintenanceEntries, (value) => value.toJson()), 'parkingEntries': _jsonList(parkingEntries, (value) => value.toJson()),
    'expenseEntries': _jsonList(expenseEntries, (value) => value.toJson()), 'documents': _jsonList(documents, (value) => value.toJson()),
    'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: _requiredId(json['id'], 'id'), name: _requiredId(json['name'], 'name'), make: _string(json['make']), model: _string(json['model']),
    plate: _string(json['plate']), vin: _string(json['vin']), odometer: _amount(json['odometer']), energyType: _string(json['energyType']).isEmpty ? 'fuel' : _string(json['energyType']),
    purchaseDate: _optionalDate(json['purchaseDate'], 'purchaseDate'), insuranceDate: _optionalDate(json['insuranceDate'], 'insuranceDate'), inspectionDate: _optionalDate(json['inspectionDate'], 'inspectionDate'),
    notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']), attachmentPaths: _pathMap(json['attachmentPaths']),
    fuelEntries: _decodeList(json['fuelEntries'], VehicleFuelEntry.fromJson), chargeEntries: _decodeList(json['chargeEntries'], VehicleChargeEntry.fromJson),
    maintenanceEntries: _decodeList(json['maintenanceEntries'], VehicleMaintenanceEntry.fromJson), parkingEntries: _decodeList(json['parkingEntries'], VehicleParkingEntry.fromJson),
    expenseEntries: _decodeList(json['expenseEntries'], VehicleExpenseEntry.fromJson), documents: _decodeList(json['documents'], VehicleDocument.fromJson),
    createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class PlantCareEvent {
  PlantCareEvent({
    required this.id, required this.plantId, required this.kind, required this.date, this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String plantId; final String kind; final DateTime date; final String notes; final List<String> imagePaths;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {'id': id, 'plantId': plantId, 'kind': kind, 'date': date.toIso8601String(), 'notes': notes, 'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String()};

  factory PlantCareEvent.fromJson(Map<String, dynamic> json) => PlantCareEvent(
    id: _requiredId(json['id'], 'id'), plantId: _requiredId(json['plantId'], 'plantId'), kind: _requiredId(json['kind'], 'kind'), date: _date(json['date'], 'date'), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']), createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class PlantHarvestEvent {
  PlantHarvestEvent({
    required this.id, required this.plantId, required this.date, this.quantity, this.unit = '', this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String plantId; final DateTime date; final double? quantity; final String unit; final String notes; final List<String> imagePaths;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {'id': id, 'plantId': plantId, 'date': date.toIso8601String(), 'quantity': quantity, 'unit': unit, 'notes': notes, 'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String()};

  factory PlantHarvestEvent.fromJson(Map<String, dynamic> json) => PlantHarvestEvent(
    id: _requiredId(json['id'], 'id'), plantId: _requiredId(json['plantId'], 'plantId'), date: _date(json['date'], 'date'), quantity: _amount(json['quantity']), unit: _string(json['unit']), notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']), createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class PlantRecord {
  PlantRecord({
    required this.id, required this.name, this.species = '', this.location = '', this.light = '', this.wateringIntervalDays,
    this.lastWatered, this.fertilizingIntervalDays, this.lastFertilized, this.plantedDate, this.harvestDate, this.healthNotes = '',
    this.imagePaths = const [], this.careHistory = const [], this.harvestHistory = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String name; final String species; final String location; final String light; final int? wateringIntervalDays;
  final DateTime? lastWatered; final int? fertilizingIntervalDays; final DateTime? lastFertilized; final DateTime? plantedDate; final DateTime? harvestDate;
  final String healthNotes; final List<String> imagePaths; final List<PlantCareEvent> careHistory; final List<PlantHarvestEvent> harvestHistory;
  final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'species': species, 'location': location, 'light': light, 'wateringIntervalDays': wateringIntervalDays,
    'lastWatered': lastWatered?.toIso8601String(), 'fertilizingIntervalDays': fertilizingIntervalDays, 'lastFertilized': lastFertilized?.toIso8601String(),
    'plantedDate': plantedDate?.toIso8601String(), 'harvestDate': harvestDate?.toIso8601String(), 'healthNotes': healthNotes, 'imagePaths': imagePaths,
    'careHistory': _jsonList(careHistory, (value) => value.toJson()), 'harvestHistory': _jsonList(harvestHistory, (value) => value.toJson()),
    'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory PlantRecord.fromJson(Map<String, dynamic> json) => PlantRecord(
    id: _requiredId(json['id'], 'id'), name: _requiredId(json['name'], 'name'), species: _string(json['species']), location: _string(json['location']), light: _string(json['light']),
    wateringIntervalDays: _integer(json['wateringIntervalDays']), lastWatered: _optionalDate(json['lastWatered'], 'lastWatered'), fertilizingIntervalDays: _integer(json['fertilizingIntervalDays']), lastFertilized: _optionalDate(json['lastFertilized'], 'lastFertilized'),
    plantedDate: _optionalDate(json['plantedDate'], 'plantedDate'), harvestDate: _optionalDate(json['harvestDate'], 'harvestDate'), healthNotes: _string(json['healthNotes']), imagePaths: _paths(json['imagePaths']),
    careHistory: _decodeList(json['careHistory'], PlantCareEvent.fromJson), harvestHistory: _decodeList(json['harvestHistory'], PlantHarvestEvent.fromJson), createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

class LifeTask {
  LifeTask({
    required this.id, required this.title, this.domain = 'general', this.linkedId, this.dueDate, this.repeatRule = 'none', this.priority = 0,
    this.completed = false, this.notes = '', this.imagePaths = const [], DateTime? createdAt, DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now().toUtc(), updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id; final String title; final String domain; final String? linkedId; final DateTime? dueDate; final String repeatRule; final int priority;
  final bool completed; final String notes; final List<String> imagePaths; final DateTime createdAt; final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'domain': domain, 'linkedId': linkedId, 'dueDate': dueDate?.toIso8601String(), 'repeatRule': repeatRule,
    'priority': priority, 'completed': completed, 'notes': notes, 'imagePaths': imagePaths, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
  };

  factory LifeTask.fromJson(Map<String, dynamic> json) => LifeTask(
    id: _requiredId(json['id'], 'id'), title: _requiredId(json['title'], 'title'), domain: _string(json['domain']).isEmpty ? 'general' : _string(json['domain']), linkedId: json['linkedId'] is String ? json['linkedId'] as String : null,
    dueDate: _optionalDate(json['dueDate'], 'dueDate'), repeatRule: _validatedRepeatRule(json['repeatRule']), priority: _integer(json['priority']) ?? 0, completed: json['completed'] == true, notes: _string(json['notes']), imagePaths: _paths(json['imagePaths']), createdAt: _date(json['createdAt'], 'createdAt'), updatedAt: _date(json['updatedAt'], 'updatedAt'),
  );
}

String _validatedRepeatRule(Object? value) {
  final rule = value is String && value.isNotEmpty ? value : 'none';
  RepeatRule.parse(rule);
  return rule;
}

class LifeWorkspace {
  LifeWorkspace({
    this.items = const [], this.homes = const [], this.vehicles = const [], this.plants = const [], this.tasks = const [], this.migration,
  });

  final List<LifeItem> items;
  final List<HomeRecord> homes;
  final List<Vehicle> vehicles;
  final List<PlantRecord> plants;
  final List<LifeTask> tasks;
  final Map<String, dynamic>? migration;

  Map<String, dynamic> toJson() => {
    'format': lifeWorkspaceFormat,
    'version': lifeWorkspaceVersion,
    'items': _jsonList(items, (value) => value.toJson()),
    'homes': _jsonList(homes, (value) => value.toJson()),
    'vehicles': _jsonList(vehicles, (value) => value.toJson()),
    'plants': _jsonList(plants, (value) => value.toJson()),
    'tasks': _jsonList(tasks, (value) => value.toJson()),
    if (migration != null) 'migration': migration,
  };

  factory LifeWorkspace.fromJson(Map<String, dynamic> json) {
    if (json['format'] != lifeWorkspaceFormat || json['version'] != lifeWorkspaceVersion) {
      throw const FormatException('Unsupported workspace format');
    }
    final items = _decodeList(json['items'], (value) => LifeItem.fromJson(value));
    final homes = _decodeList(json['homes'], HomeRecord.fromJson);
    final vehicles = _decodeList(json['vehicles'], Vehicle.fromJson);
    final plants = _decodeList(json['plants'], PlantRecord.fromJson);
    final tasks = _decodeList(json['tasks'], LifeTask.fromJson);
    _ensureGlobalIds(items, homes, vehicles, plants, tasks);
    return LifeWorkspace(
      items: items,
      homes: homes,
      vehicles: vehicles,
      plants: plants,
      tasks: tasks,
      migration: json['migration'] is Map
          ? Map<String, dynamic>.from(json['migration'] as Map)
          : null,
    );
  }

  LifeWorkspace copyWith({
    List<LifeItem>? items,
    List<HomeRecord>? homes,
    List<Vehicle>? vehicles,
    List<PlantRecord>? plants,
    List<LifeTask>? tasks,
    Map<String, dynamic>? migration,
  }) => LifeWorkspace(
    items: items ?? this.items,
    homes: homes ?? this.homes,
    vehicles: vehicles ?? this.vehicles,
    plants: plants ?? this.plants,
    tasks: tasks ?? this.tasks,
    migration: migration ?? this.migration,
  );

  static void _ensureGlobalIds(
    List<LifeItem> items,
    List<HomeRecord> homes,
    List<Vehicle> vehicles,
    List<PlantRecord> plants,
    List<LifeTask> tasks,
  ) {
    final ids = <String>{};
    for (final record in [...items, ...homes, ...vehicles, ...plants, ...tasks]) {
      if (!ids.add((record as dynamic).id as String)) {
        throw const FormatException('Duplicate record id in workspace');
      }
    }
  }
}
