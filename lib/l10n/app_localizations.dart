import 'package:flutter/material.dart';

import '../models/life_item.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const delegate = _AppLocalizationsDelegate();
  static const supportedLocales = [Locale('zh', 'CN')];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      const AppLocalizations(Locale('zh', 'CN'));

  String get appTitle => '生活工具';
  String get homeTitle => '生活总览';
  String get itemsTitle => '物品';
  String get settingsTitle => '设置';
  String get recentItems => '最近添加';
  String get dataManagement => '数据管理';
  String get localStorage => '本地存储';
  String get localStorageDescription => '数据保存在当前设备，支持 JSON 备份导入导出。';
  String get storageUnavailable => '当前设备暂不支持持久化，数据仅在本次运行期间保留。';
  String get overviewNavigation => '总览';
  String get overviewSubtitle => '把重要物品收在一个地方';
  String get allItems => '全部物品';
  String get addItem => '添加物品';
  String get searchHint => '搜索物品名称、品牌或备注';
  String get emptyTitle => '还没有物品';
  String get emptySubtitle => '先添加一个物品，开始整理你的生活';
  String get noSearchResult => '没有找到匹配的物品';
  String get commonInformation => '基础信息';
  String get categoryInformation => '分类信息';
  String get name => '名称';
  String get category => '板块';
  String get quantity => '数量';
  String get unit => '单位';
  String get brand => '品牌';
  String get purchasePlace => '购买地点';
  String get purchaseDate => '购买日期';
  String get notes => '备注';
  String get itemType => '物品类型';
  String get productionDate => '生产日期';
  String get expiryDate => '有效期';
  String get storage => '储存方式';
  String get specification => '规格';
  String get dosage => '用法用量';
  String get contraindications => '禁忌';
  String get instructions => '使用说明';
  String get size => '尺码';
  String get color => '颜色';
  String get material => '材质';
  String get season => '季节';
  String get location => '房间/位置';
  String get warrantyDate => '保修到期日';
  String get usage => '使用场景';
  String get model => '型号';
  String get documentExpiry => '证件有效期';
  String get save => '保存';
  String get cancel => '取消';
  String get edit => '编辑';
  String get delete => '删除';
  String get importAction => '导入备份';
  String get exportAction => '导出备份';
  String get importPreviewTitle => '确认导入';
  String get importPreviewBody => '发现 {count} 个物品，将新增或更新本地记录。';
  String get confirm => '确认';
  String get confirmDeleteTitle => '删除物品？';
  String get confirmDeleteBody => '删除后无法从当前设备恢复，确定继续吗？';
  String get addImage => '添加图片';
  String get replaceImage => '更换图片';
  String get removeImage => '移除图片';
  String get noImage => '暂无图片';
  String get requiredName => '请输入物品名称';
  String get saved => '物品已保存';
  String get deleted => '物品已删除';
  String get imported => '备份导入完成';
  String get exported => '备份已导出';
  String get exportEmpty => '当前没有可导出的物品';
  String get invalidBackup => '备份文件无效或版本不支持';
  String get operationFailed => '操作失败，请稍后重试';
  String get imageFailed => '图片读取失败，请重新选择';
  String get food => '食品/药品';
  String get medicine => '药品';
  String get foodItem => '食品';
  String get clothing => '衣';
  String get housing => '住';
  String get travel => '行';

  String categoryLabel(LifeCategory category) => switch (category) {
    LifeCategory.clothing => clothing,
    LifeCategory.food => food,
    LifeCategory.housing => housing,
    LifeCategory.travel => travel,
  };

  String detailLabel(String key) => switch (key) {
    'kind' => itemType,
    'productionDate' => productionDate,
    'expiryDate' => expiryDate,
    'storage' => storage,
    'specification' => specification,
    'dosage' => dosage,
    'contraindications' => contraindications,
    'instructions' => instructions,
    'size' => size,
    'color' => color,
    'material' => material,
    'season' => season,
    'location' => location,
    'warrantyDate' => warrantyDate,
    'usage' => usage,
    'model' => model,
    'documentExpiry' => documentExpiry,
    _ => key,
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'zh';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
