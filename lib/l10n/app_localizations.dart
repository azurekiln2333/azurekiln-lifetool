import 'package:flutter/material.dart';

import '../models/life_item.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const delegate = _AppLocalizationsDelegate();
  static const supportedLocales = [Locale('zh', 'CN'), Locale('en', 'US')];

  bool get _english => locale.languageCode == 'en';

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      const AppLocalizations(Locale('zh', 'CN'));

  String _text(String zh, String en) => _english ? en : zh;

  String get appTitle => _text('生活工具', 'Life Tool');
  String get homeTitle => _text('生活总览', 'Life overview');
  String get itemsTitle => _text('物品', 'Items');
  String get settingsTitle => _text('设置', 'Settings');
  String get recentItems => _text('最近添加', 'Recently added');
  String get localStorage => _text('本地存储', 'Local storage');
  String get localStorageDescription =>
      _text('数据和图片保存在当前设备。', 'Data and images stay on this device.');
  String get storageUnavailable => _text(
    '当前设备暂不支持持久化，数据仅在本次运行期间保留。',
    'Persistent storage is unavailable; data lasts for this session only.',
  );
  String get overviewNavigation => _text('总览', 'Overview');
  String get overviewSubtitle =>
      _text('把重要物品收在一个地方', 'Keep the things that matter in one place');
  String get allItems => _text('全部物品', 'All items');
  String get addItem => _text('添加物品', 'Add item');
  String get addTask => _text('添加任务', 'Add task');
  String get homes => _text('住家', 'Homes');
  String get vehicles => _text('车辆', 'Vehicles');
  String get plants => _text('植物', 'Plants');
  String get tasks => _text('任务', 'Tasks');
  String get todayFocus => _text('今天要处理', 'Today\'s focus');
  String get viewAll => _text('查看全部', 'View all');
  String get noAssistantWork => _text('暂时没有待处理事项', 'Nothing needs attention');
  String get noAssistantWorkDescription => _text('新增记录后，这里会显示维护、照料和到期任务。', 'Maintenance, care and due tasks will appear here.');
  String get completeTask => _text('完成任务', 'Complete task');
  String get waterPlant => _text('浇水', 'Water');
  String get fertilizePlant => _text('施肥', 'Fertilize');
  String get open => _text('打开', 'Open');
  String get taskPageTitle => _text('共享任务', 'Shared tasks');
  String get editTask => _text('编辑任务', 'Edit task');
  String get noTasks => _text('还没有任务', 'No tasks yet');
  String get noDueDate => _text('未设置日期', 'No due date');
  String get taskTitle => _text('任务标题', 'Task title');
  String get requiredTaskTitle => _text('请输入任务标题', 'Enter a task title');
  String get taskDomain => _text('所属模块', 'Module');
  String get taskDueDate => _text('截止日期', 'Due date');
  String get taskRepeat => _text('重复规则', 'Repeat rule');
  String get taskPriority => _text('优先级', 'Priority');
  String get taskNotes => _text('任务备注', 'Task notes');
  String get selectDate => _text('选择日期', 'Select date');
  String domainLabel(String domain) => switch (domain) {
    'home' => homes,
    'vehicle' => vehicles,
    'plant' => plants,
    'item' => itemsTitle,
    _ => _text('通用', 'General'),
  };
  String repeatLabel(String rule) => switch (rule) {
    'daily:1' => _text('每天', 'Daily'),
    'weekly:1' => _text('每周', 'Weekly'),
    'monthly:1' => _text('每月', 'Monthly'),
    'yearly:1' => _text('每年', 'Yearly'),
    _ => _text('不重复', 'Does not repeat'),
  };
  String priorityLabel(int priority) => switch (priority) {
    2 => _text('高', 'High'),
    1 => _text('中', 'Medium'),
    _ => _text('普通', 'Normal'),
  };
  String get searchHint => _text('搜索物品名称、品牌或备注', 'Search name, brand or notes');
  String get clearSearch => _text('清除搜索', 'Clear search');
  String get emptyTitle => _text('还没有物品', 'No items yet');
  String get emptySubtitle =>
      _text('先添加一个物品，开始整理你的生活', 'Add an item to start organizing your life');
  String get noSearchResult => _text('没有找到匹配的物品', 'No matching items');
  String get commonInformation => _text('基础信息', 'Basic information');
  String get categoryInformation => _text('分类信息', 'Category information');
  String get batchAdd => _text('批量添加', 'Add in bulk');
  String get noImagesSelected => _text('还没有选择图片', 'No images selected');
  String get unnamedItem => _text('未命名物品', 'Unnamed item');
  String get batchSaveFailed =>
      _text('批量保存失败，请重试', 'Batch save failed. Try again.');
  String selectedImageCount(int count) =>
      _text('已选 $count 张图片', '$count images selected');
  String addItems(int count) => _text('添加 $count 件物品', 'Add $count items');
  String batchItemsSaved(int count) =>
      _text('已添加 $count 件物品', 'Added $count items');
  String get name => _text('名称', 'Name');
  String get category => _text('板块', 'Category');
  String get quantity => _text('数量', 'Quantity');
  String get unit => _text('单位', 'Unit');
  String get brand => _text('品牌', 'Brand');
  String get purchasePlace => _text('购买地点', 'Purchase place');
  String get purchaseDate => _text('购买日期', 'Purchase date');
  String get notes => _text('备注', 'Notes');
  String get itemType => _text('物品类型', 'Item type');
  String get productionDate => _text('生产日期', 'Production date');
  String get expiryDate => _text('有效期', 'Expiry date');
  String get storage => _text('储存方式', 'Storage');
  String get specification => _text('规格', 'Specification');
  String get dosage => _text('用法用量', 'Dosage');
  String get contraindications => _text('禁忌', 'Contraindications');
  String get instructions => _text('使用说明', 'Instructions');
  String get size => _text('尺码', 'Size');
  String get color => _text('颜色', 'Color');
  String get material => _text('材质', 'Material');
  String get season => _text('季节', 'Season');
  String get location => _text('房间/位置', 'Room / location');
  String get purchasePrice => _text('购买价格', 'Purchase price');
  String get currency => _text('币种', 'Currency');
  String get serialNumber => _text('序列号', 'Serial number');
  String get barcode => _text('条码', 'Barcode');
  String get tagsHint => _text('标签（用逗号分隔）', 'Tags, separated by commas');
  String get favorite => _text('收藏', 'Favorite');
  String get archived => _text('归档', 'Archived');
  String get reminderWindow => _text('提前提醒', 'Reminder window');
  String daysBefore(int days) => _english ? '$days days before' : '提前 $days 天';
  String get warrantyDate => _text('保修到期日', 'Warranty expiry');
  String get usage => _text('使用场景', 'Usage');
  String get model => _text('型号', 'Model');
  String get documentExpiry => _text('证件有效期', 'Document expiry');
  String get save => _text('保存', 'Save');
  String get cancel => _text('取消', 'Cancel');
  String get edit => _text('编辑', 'Edit');
  String get delete => _text('删除', 'Delete');
  String get importAction => _text('导入备份', 'Import backup');
  String get exportAction => _text('导出备份', 'Export backup');
  String get importPreviewTitle => _text('确认导入', 'Confirm import');
  String importPreviewBody(int count) => _text(
    '发现 $count 个物品，将新增或更新本地记录。',
    '$count items will be added or updated.',
  );
  String get confirm => _text('确认', 'Confirm');
  String get confirmDeleteTitle => _text('删除物品？', 'Delete item?');
  String get confirmDeleteBody => _text('删除后无法从当前设备恢复，确定继续吗？', 'This item cannot be recovered on this device. Continue?');
  String get addImage => _text('添加图片', 'Add images');
  String get replaceImage => _text('更换图片', 'Replace images');
  String get removeImage => _text('移除图片', 'Remove image');
  String get noImage => _text('暂无图片', 'No images');
  String get addInstructionImage => _text('添加使用说明图片', 'Add instruction images');
  String get requiredName => _text('请输入物品名称', 'Enter an item name');
  String get saved => _text('物品已保存', 'Item saved');
  String get deleted => _text('物品已删除', 'Item deleted');
  String get imported => _text('完整备份导入完成', 'Full backup imported');
  String get exported => _text('完整备份已导出', 'Full backup exported');
  String get exportEmpty => _text('当前没有可导出的物品', 'There are no items to export');
  String get invalidBackup => _text('备份文件无效或版本不支持', 'The backup is invalid or unsupported');
  String get operationFailed => _text('操作失败，请稍后重试', 'Operation failed. Try again later.');
  String get imageFailed => _text('图片读取失败，请重新选择', 'Could not read the image. Select it again.');
  String get food => _text('食品/药品', 'Food / medicine');
  String get medicine => _text('药品', 'Medicine');
  String get foodItem => _text('食品', 'Food');
  String get clothing => _text('衣', 'Clothing');
  String get housing => _text('住', 'Housing');
  String get travel => _text('行', 'Travel');
  String get dataSettings => _text('数据与备份', 'Data and backup');
  String get dataSettingsDescription => _text('导入导出完整数据和图片资源', 'Import and export data with image resources');
  String get mediaSettings => _text('媒体与存储', 'Media and storage');
  String get mediaSettingsDescription => _text('查看应用数据目录和图片数量', 'View the app data directory and image count');
  String get languageSettings => _text('语言', 'Language');
  String get languageSettingsDescription => _text('切换应用显示语言', 'Change the app language');
  String get helpSettings => _text('使用说明', 'How to use');
  String get helpSettingsDescription => _text('了解图片、备份和物品管理', 'Learn about media, backups and item management');
  String get aboutSettings => _text('关于', 'About');
  String get languageChinese => _text('简体中文', 'Simplified Chinese');
  String get languageEnglish => _text('English', 'English');
  String get dataDirectory => _text('应用数据目录', 'App data directory');
  String get imageDirectory => _text('图片目录', 'Image directory');
  String get imageDirectoryValue => 'images/';
  String get directoryUnavailable => _text('当前平台不可用', 'Unavailable on this platform');
  String get storedImageCount => _text('已保存图片', 'Stored images');
  String get remindersTitle => _text('提醒', 'Reminders');
  String get legacyReminders => _text('物品提醒', 'Item reminders');
  String get reminderSubtitle =>
      _text('集中查看即将到期和保修到期的物品', 'Track upcoming expiry and warranty dates');
  String get noReminders => _text('当前没有需要提醒的物品', 'No reminders right now');
  String get upcomingTitle => _text('即将处理', 'Coming up');
  String get activeItems => _text('在用物品', 'Active items');
  String get favoriteCount => _text('收藏数量', 'Favorites');
  String get expiryReminder => _text('有效期到期', 'Expiry');
  String get warrantyReminder => _text('保修到期', 'Warranty');
  String get overdue => _text('已逾期', 'Overdue');
  String get statisticsTitle => _text('数据统计', 'Statistics');
  String get attachmentCount => _text('附件数量', 'Attachments');
  String get totalValue => _text('记录的购买总价', 'Recorded purchase value');
  String get currencySymbol => _english ? 'CNY' : '￥';
  String get locationStatistics => _text('位置分布', 'Locations');
  String get noLocationData => _text('还没有填写位置', 'No location data');
  String get archiveTitle => _text('归档物品', 'Archived items');
  String get archiveDescription => _text('查看并恢复暂时不使用的物品', 'Review and restore items set aside');
  String get noArchivedItems => _text('还没有归档物品', 'No archived items');
  String get restore => _text('恢复', 'Restore');
  String get catalogTitle => _text('分类与资料', 'Catalog');
  String get catalogDescription => _text('查看分类、标签和位置分布', 'Review categories, tags and locations');
  String get tagsTitle => _text('标签', 'Tags');
  String get noTags => _text('还没有标签', 'No tags yet');
  String get favoritesOnly => _text('只看收藏', 'Favorites only');
  String get showArchived => _text('显示归档', 'Show archived');
  String sortLabel(String mode) => switch (mode) {
    'name' => _text('按名称', 'By name'),
    'price' => _text('按价格', 'By price'),
    'reminder' => _text('按提醒', 'By reminder'),
    _ => _text('按最近更新', 'Recently updated'),
  };
  String get backupFormatDescription => _text('ZIP 包含物品数据、图片资源和清单文件。', 'The ZIP contains item data, image resources and a manifest.');
  String get helpBody => _text(
    '添加物品时可以选择多张图片。图片会保存到应用数据目录的 images 文件夹。导出备份会把数据和图片一起打包，导入后会自动恢复。',
    'You can select multiple images for an item. Images are stored in the app data images folder. Backups include both data and images and restore them together.',
  );
  String get appVersion => _text('版本 1.0.0', 'Version 1.0.0');
  String get imageCount => _text('张图片', ' images');
  String get fileSize => _text('文件大小', 'File size');
  String get previousImage => _text('上一张图片', 'Previous image');
  String get nextImage => _text('下一张图片', 'Next image');
  String get moveImageLeft => _text('向前移动', 'Move earlier');
  String get moveImageRight => _text('向后移动', 'Move later');
  String get removeAttachment => _text('移除附件', 'Remove attachment');
  String get noInstructionImage => _text('暂无使用说明图片', 'No instruction images');
  String get attachments => _text('资料附件', 'Attachments');
  String get addAttachment => _text('添加附件图片', 'Add attachment images');

  String attachmentLabel(String role) => switch (role) {
    'receipt' => _text('收据/发票', 'Receipt / invoice'),
    'manual' => _text('说明书', 'Manual'),
    'warranty' => _text('保修凭证', 'Warranty proof'),
    'service' => _text('维修记录', 'Service record'),
    _ => role,
  };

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

  String categoryCount(int count) => _english ? '$count' : '$count 件';

  String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'zh' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) => false;
}
