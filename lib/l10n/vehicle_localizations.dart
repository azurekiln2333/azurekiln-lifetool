import 'package:flutter/material.dart';

/// Labels for the vehicle module. The host can inject a custom instance when
/// its localization delegate is ready; the default follows the current locale.
class VehicleLabels {
  const VehicleLabels(this.locale);

  final Locale locale;

  bool get _english => locale.languageCode == 'en';

  String _text(String zh, String en) => _english ? en : zh;

  String get vehicles => _text('车辆', 'Vehicles');
  String get addVehicle => _text('添加车辆', 'Add vehicle');
  String get addTask => _text('添加任务', 'Add task');
  String get editVehicle => _text('编辑车辆', 'Edit vehicle');
  String get vehicleDetails => _text('车辆详情', 'Vehicle details');
  String get noVehicles => _text('还没有车辆', 'No vehicles yet');
  String get noVehiclesDescription =>
      _text('添加第一辆车，开始记录用车成本和维护。', 'Add a vehicle to track costs and maintenance.');
  String get noRecords => _text('暂无记录', 'No records yet');
  String get name => _text('昵称', 'Nickname');
  String get make => _text('品牌', 'Make');
  String get model => _text('车型', 'Model');
  String get plate => _text('车牌', 'Plate');
  String get vin => _text('车架号', 'VIN');
  String get odometer => _text('里程（公里）', 'Odometer (km)');
  String get energyType => _text('能源类型', 'Energy type');
  String get fuel => _text('燃油', 'Fuel');
  String get hybrid => _text('混合动力', 'Hybrid');
  String get electric => _text('纯电', 'Electric');
  String get other => _text('其他', 'Other');
  String get purchaseDate => _text('购买日期', 'Purchase date');
  String get insuranceDate => _text('保险到期', 'Insurance expiry');
  String get inspectionDate => _text('年检到期', 'Inspection expiry');
  String get documentExpiry => _text('证件有效期', 'Document expiry');
  String get date => _text('日期', 'Date');
  String get startDate => _text('开始时间', 'Start date');
  String get endDate => _text('结束时间', 'End date');
  String get title => _text('项目', 'Title');
  String get quantity => _text('数量', 'Quantity');
  String get unit => _text('单位', 'Unit');
  String get amount => _text('金额', 'Amount');
  String get currency => _text('币种', 'Currency');
  String get station => _text('加油站', 'Station');
  String get provider => _text('服务商', 'Provider');
  String get duration => _text('时长（分钟）', 'Duration (minutes)');
  String get energy => _text('充电量（kWh）', 'Energy (kWh)');
  String get location => _text('地点', 'Location');
  String get category => _text('类别', 'Category');
  String get nextDueDate => _text('下次日期', 'Next due date');
  String get nextDueOdometer => _text('下次里程（公里）', 'Next odometer (km)');
  String get documentType => _text('证件类型', 'Document type');
  String get insurance => _text('保险', 'Insurance');
  String get inspection => _text('年检', 'Inspection');
  String get registration => _text('登记证', 'Registration');
  String get documents => _text('证件', 'Documents');
  String get photos => _text('照片', 'Photos');
  String get addPhotos => _text('添加照片', 'Add photos');
  String photosCount(int count) => _english ? '$count photos' : '$count 张照片';
  String get notes => _text('备注', 'Notes');
  String get save => _text('保存', 'Save');
  String get cancel => _text('取消', 'Cancel');
  String get edit => _text('编辑', 'Edit');
  String get delete => _text('删除', 'Delete');
  String get addFuel => _text('添加加油记录', 'Add fuel');
  String get addCharging => _text('添加充电记录', 'Add charging');
  String get addMaintenance => _text('添加维护记录', 'Add maintenance');
  String get addParking => _text('添加停车记录', 'Add parking');
  String get addExpense => _text('添加费用记录', 'Add expense');
  String get addInsurance => _text('添加保险', 'Add insurance');
  String get addInspection => _text('添加年检', 'Add inspection');
  String get addDocument => _text('添加证件', 'Add document');
  String get fuelRecords => _text('加油记录', 'Fuel');
  String get chargingRecords => _text('充电记录', 'Charging');
  String get maintenanceRecords => _text('维护记录', 'Maintenance');
  String get parkingRecords => _text('停车记录', 'Parking');
  String get expenseRecords => _text('费用记录', 'Expenses');
  String get insuranceAndInspection => _text('保险与年检', 'Insurance & inspection');
  String get totalCosts => _text('累计费用', 'Total costs');
  String get requiredName => _text('请输入车辆昵称', 'Enter a vehicle nickname');
  String get requiredTitle => _text('请输入项目名称', 'Enter a title');
  String get requiredAmount => _text('请输入金额', 'Enter an amount');
  String get invalidNumber => _text('请输入有效数字', 'Enter a valid number');
  String get confirmDeleteTitle => _text('删除车辆？', 'Delete vehicle?');
  String get confirmDeleteBody =>
      _text('车辆及其记录将从当前设备移除。', 'The vehicle and its records will be removed from this device.');
  String get saved => _text('已保存', 'Saved');
  String get photoFailed => _text('照片读取失败，请重试', 'Could not read photos. Try again.');
  String get recordSaved => _text('记录已保存', 'Record saved');
  String get fuelUnit => _text('L', 'L');
  String get chargingUnit => _text('kWh', 'kWh');
  String get minutes => _text('分钟', 'minutes');
  String formatDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  String amountValue(double value, String currency) =>
      '$currency ${value.toStringAsFixed(2)}';

  static VehicleLabels fromContext(BuildContext context) =>
      VehicleLabels(Localizations.localeOf(context));
}
