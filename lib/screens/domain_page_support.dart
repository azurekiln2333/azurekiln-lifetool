import 'package:flutter/material.dart';

class DomainPageText {
  DomainPageText(BuildContext context)
      : english = Localizations.localeOf(context).languageCode == 'en';

  final bool english;

  String get home => english ? 'Homes' : '家庭';
  String get garden => english ? 'Garden' : '花园';
  String get add => english ? 'Add' : '添加';
  String get save => english ? 'Save' : '保存';
  String get cancel => english ? 'Cancel' : '取消';
  String get edit => english ? 'Edit' : '编辑';
  String get delete => english ? 'Delete' : '删除';
  String get name => english ? 'Name' : '名称';
  String get type => english ? 'Type' : '类型';
  String get room => english ? 'Room / area' : '房间 / 区域';
  String get status => english ? 'Status' : '状态';
  String get notes => english ? 'Notes' : '备注';
  String get cost => english ? 'Cost' : '费用';
  String get date => english ? 'Date' : '日期';
  String get nextMaintenance => english ? 'Next maintenance' : '下次维护';
  String get maintenance => english ? 'Maintenance' : '维护';
  String get assets => english ? 'Assets' : '资产';
  String get addAsset => english ? 'Add asset' : '添加资产';
  String get addMaintenance => english ? 'Add maintenance' : '添加维护';
  String get addTask => english ? 'Add task' : '添加任务';
  String get noHomes => english ? 'No home records yet' : '还没有家庭记录';
  String get noPlants => english ? 'No plants yet' : '还没有植物记录';
  String get homeLoadError => english ? 'Unable to load home records.' : '无法加载家庭记录。';
  String get gardenLoadError => english ? 'Unable to load garden records.' : '无法加载花园记录。';
  String get homeDescription => english
      ? 'Rooms, appliances, utilities, and their maintenance history.'
      : '管理房间、电器、设施和维护记录。';
  String get plantDescription => english
      ? 'Track light, watering, fertilizing, and harvest history.'
      : '记录光照、浇水、施肥和收获历史。';
  String get homeDetails => english ? 'Home details' : '家庭信息';
  String get plantDetails => english ? 'Plant details' : '植物信息';
  String get homeAsset => english ? 'Home asset' : '家庭资产';
  String get maintenanceEntry => english ? 'Maintenance entry' : '维护记录';
  String get kind => english ? 'Kind' : '类别';
  String get repeat => english ? 'Repeat' : '重复';
  String get none => english ? 'None' : '不重复';
  String get daily => english ? 'Daily' : '每天';
  String get weekly => english ? 'Weekly' : '每周';
  String get monthly => english ? 'Monthly' : '每月';
  String get gardenPlant => english ? 'Plant' : '植物';
  String get species => english ? 'Species' : '品种';
  String get location => english ? 'Location' : '位置';
  String get light => english ? 'Sunlight' : '光照';
  String get wateringInterval => english ? 'Water every (days)' : '浇水间隔（天）';
  String get fertilizingInterval => english ? 'Fertilize every (days)' : '施肥间隔（天）';
  String get lastWatered => english ? 'Last watered' : '上次浇水';
  String get lastFertilized => english ? 'Last fertilized' : '上次施肥';
  String get plantedDate => english ? 'Planted date' : '种植日期';
  String get harvestDate => english ? 'Harvest date' : '收获日期';
  String get healthNotes => english ? 'Health / pest notes' : '健康 / 虫害备注';
  String get care => english ? 'Care' : '养护';
  String get careHistory => english ? 'Care history' : '养护历史';
  String get harvestHistory => english ? 'Harvest history' : '收获历史';
  String get water => english ? 'Water' : '浇水';
  String get fertilize => english ? 'Fertilize' : '施肥';
  String get addHarvest => english ? 'Add harvest' : '添加收获';
  String get quantity => english ? 'Quantity' : '数量';
  String get unit => english ? 'Unit' : '单位';
  String get noHistory => english ? 'No history yet' : '暂无历史记录';
  String get requiredName => english ? 'Enter a name' : '请输入名称';
  String get deletePrompt => english
      ? 'Delete this record? This cannot be undone.'
      : '删除这条记录？此操作无法撤销。';
  String get confirm => english ? 'Confirm' : '确认';
  String get today => english ? 'Today' : '今天';
  String get overdue => english ? 'Overdue' : '已逾期';
  String get due => english ? 'Due' : '待处理';
  String get noDate => english ? 'Not set' : '未设置';
  String get saved => english ? 'Saved' : '已保存';
  String get assetKindRoom => english ? 'Room' : '房间';
  String get assetKindAppliance => english ? 'Appliance' : '电器';
  String get assetKindUtility => english ? 'Utility' : '设施';
  String get assetKindDocument => english ? 'Document' : '文档';

  String careKind(String kind) => switch (kind) {
        'water' => water,
        'fertilize' => fertilize,
        'prune' => english ? 'Prune' : '修剪',
        'pest' => english ? 'Pest treatment' : '虫害处理',
        'repot' => english ? 'Repot' : '换盆',
        _ => kind,
      };

  String repeatLabel(String value) => switch (value) {
        'none' => none,
        'daily:1' => daily,
        'weekly:1' => weekly,
        'monthly:1' => monthly,
        _ => value,
      };

  String homeKind(String value) => switch (value) {
        'home' => home,
        'room' => assetKindRoom,
        'property' => english ? 'Property' : '房产',
        _ => value,
      };

  String assetKind(String value) => switch (value) {
        'room' => assetKindRoom,
        'appliance' => assetKindAppliance,
        'utility' => assetKindUtility,
        'document' => assetKindDocument,
        _ => value,
      };
}

String newDomainId(String prefix) =>
    '$prefix-${DateTime.now().microsecondsSinceEpoch}';

String formatDomainDate(DateTime? value, DomainPageText text) {
  if (value == null) return text.noDate;
  return '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

Future<DateTime?> chooseDomainDate(
  BuildContext context,
  DateTime? initial,
) async {
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
    initialDate: initial ?? now,
  );
}

String? requiredDomainText(String value, DomainPageText text) =>
    value.trim().isEmpty ? text.requiredName : null;
