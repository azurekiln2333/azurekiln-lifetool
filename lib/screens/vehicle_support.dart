import '../models/vehicle.dart';

const Object _vehicleUnset = Object();

Vehicle vehicleCopyWith(
  Vehicle vehicle, {
  String? name,
  String? make,
  String? model,
  String? plate,
  String? vin,
  Object? odometer = _vehicleUnset,
  String? energyType,
  Object? purchaseDate = _vehicleUnset,
  Object? insuranceDate = _vehicleUnset,
  Object? inspectionDate = _vehicleUnset,
  String? notes,
  List<String>? imagePaths,
  Map<String, List<String>>? attachmentPaths,
  List<VehicleFuelEntry>? fuelEntries,
  List<VehicleChargeEntry>? chargeEntries,
  List<VehicleMaintenanceEntry>? maintenanceEntries,
  List<VehicleParkingEntry>? parkingEntries,
  List<VehicleExpenseEntry>? expenseEntries,
  List<VehicleDocument>? documents,
}) => Vehicle(
  id: vehicle.id,
  name: name ?? vehicle.name,
  make: make ?? vehicle.make,
  model: model ?? vehicle.model,
  plate: plate ?? vehicle.plate,
  vin: vin ?? vehicle.vin,
  odometer: identical(odometer, _vehicleUnset)
      ? vehicle.odometer
      : odometer as double?,
  energyType: energyType ?? vehicle.energyType,
  purchaseDate: identical(purchaseDate, _vehicleUnset)
      ? vehicle.purchaseDate
      : purchaseDate as DateTime?,
  insuranceDate: identical(insuranceDate, _vehicleUnset)
      ? vehicle.insuranceDate
      : insuranceDate as DateTime?,
  inspectionDate: identical(inspectionDate, _vehicleUnset)
      ? vehicle.inspectionDate
      : inspectionDate as DateTime?,
  notes: notes ?? vehicle.notes,
  imagePaths: imagePaths ?? vehicle.imagePaths,
  attachmentPaths: attachmentPaths ?? vehicle.attachmentPaths,
  fuelEntries: fuelEntries ?? vehicle.fuelEntries,
  chargeEntries: chargeEntries ?? vehicle.chargeEntries,
  maintenanceEntries: maintenanceEntries ?? vehicle.maintenanceEntries,
  parkingEntries: parkingEntries ?? vehicle.parkingEntries,
  expenseEntries: expenseEntries ?? vehicle.expenseEntries,
  documents: documents ?? vehicle.documents,
  createdAt: vehicle.createdAt,
  updatedAt: DateTime.now().toUtc(),
);

String vehicleDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

double? parseVehicleNumber(String value) => double.tryParse(value.trim());

int? parseVehicleInteger(String value) => int.tryParse(value.trim());
