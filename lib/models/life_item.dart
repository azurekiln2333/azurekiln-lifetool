import 'dart:convert';

enum LifeCategory { clothing, food, housing, travel }

extension LifeCategoryKey on LifeCategory {
  String get key => switch (this) {
    LifeCategory.clothing => 'clothing',
    LifeCategory.food => 'food',
    LifeCategory.housing => 'housing',
    LifeCategory.travel => 'travel',
  };

  static LifeCategory fromKey(String value) => switch (value) {
    'clothing' => LifeCategory.clothing,
    'food' => LifeCategory.food,
    'housing' => LifeCategory.housing,
    'travel' => LifeCategory.travel,
    _ => throw const FormatException('Unknown life category'),
  };
}

const categoryDetailKeys = <LifeCategory, List<String>>{
  LifeCategory.clothing: ['size', 'color', 'material', 'season'],
  LifeCategory.food: [
    'kind',
    'productionDate',
    'expiryDate',
    'storage',
    'specification',
    'dosage',
    'contraindications',
    'instructions',
  ],
  LifeCategory.housing: ['location', 'warrantyDate'],
  LifeCategory.travel: ['usage', 'model', 'documentExpiry'],
};

class LifeItem {
  const LifeItem({
    required this.id,
    required this.name,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    this.quantity = '',
    this.unit = '',
    this.brand = '',
    this.purchasePlace = '',
    this.purchaseDate,
    this.notes = '',
    this.imageBase64 = '',
    this.imageMimeType = '',
    this.imagePaths = const [],
    this.detailImagePaths = const {},
    this.attachmentPaths = const {},
    this.favorite = false,
    this.archived = false,
    this.tags = const [],
    this.location = '',
    this.purchasePrice,
    this.currency = 'CNY',
    this.serialNumber = '',
    this.barcode = '',
    this.expiryDate,
    this.warrantyDate,
    this.reminderDays = 30,
    this.details = const {},
  });

  final String id;
  final String name;
  final LifeCategory category;
  final String quantity;
  final String unit;
  final String brand;
  final String purchasePlace;
  final DateTime? purchaseDate;
  final String notes;
  final String imageBase64;
  final String imageMimeType;
  final List<String> imagePaths;
  final Map<String, List<String>> detailImagePaths;
  final Map<String, List<String>> attachmentPaths;
  final bool favorite;
  final bool archived;
  final List<String> tags;
  final String location;
  final double? purchasePrice;
  final String currency;
  final String serialNumber;
  final String barcode;
  final DateTime? expiryDate;
  final DateTime? warrantyDate;
  final int reminderDays;
  final Map<String, String> details;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() {
    final value = <String, dynamic>{
      'id': id,
      'name': name,
      'category': category.key,
      'quantity': quantity,
      'unit': unit,
      'brand': brand,
      'purchasePlace': purchasePlace,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'notes': notes,
      'imageMimeType': imageMimeType,
      'imagePaths': imagePaths,
      'detailImagePaths': detailImagePaths,
      'attachmentPaths': attachmentPaths,
      'favorite': favorite,
      'archived': archived,
      'tags': tags,
      'location': location,
      'purchasePrice': purchasePrice,
      'currency': currency,
      'serialNumber': serialNumber,
      'barcode': barcode,
      'expiryDate': expiryDate?.toIso8601String(),
      'warrantyDate': warrantyDate?.toIso8601String(),
      'reminderDays': reminderDays,
      'details': details,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
    if (imageBase64.isNotEmpty) value['imageBase64'] = imageBase64;
    return value;
  }

  factory LifeItem.fromJson(Map<String, dynamic> json) {
    String requiredString(String key, {bool allowEmpty = false}) {
      final value = json[key];
      if (value is! String || (!allowEmpty && value.trim().isEmpty)) {
        throw FormatException('Invalid item field: $key');
      }
      return value;
    }

    String optionalString(String key) =>
        json[key] is String ? json[key] as String : '';

    DateTime? optionalDate(String key) {
      final value = json[key];
      if (value == null || value == '') return null;
      if (value is! String) throw FormatException('Invalid date field: $key');
      return DateTime.tryParse(value) ??
          (throw FormatException('Invalid date field: $key'));
    }

    final rawDetails = json['details'];
    final details = <String, String>{};
    if (rawDetails != null) {
      if (rawDetails is! Map) {
        throw const FormatException('Invalid details field');
      }
      for (final entry in rawDetails.entries) {
        if (entry.key is! String || entry.value is! String) {
          throw const FormatException('Invalid detail value');
        }
        if ((entry.value as String).trim().isNotEmpty) {
          details[entry.key as String] = entry.value as String;
        }
      }
    }

    final imageBase64 = optionalString('imageBase64');
    if (imageBase64.isNotEmpty) {
      try {
        base64Decode(imageBase64);
      } on FormatException {
        throw const FormatException('Invalid image data');
      }
    }

    final rawImagePaths = json['imagePaths'];
    final imagePaths = rawImagePaths is List
        ? rawImagePaths.whereType<String>().where(_isRelativePath).toList()
        : <String>[];
    final rawDetailImagePaths = json['detailImagePaths'];
    final detailImagePaths = <String, List<String>>{};
    if (rawDetailImagePaths is Map) {
      for (final entry in rawDetailImagePaths.entries) {
        if (entry.key is! String || entry.value is! List) continue;
        final paths = (entry.value as List)
            .whereType<String>()
            .where(_isRelativePath)
            .toList();
        if (paths.isNotEmpty) detailImagePaths[entry.key as String] = paths;
      }
    }
    final rawAttachmentPaths = json['attachmentPaths'];
    final attachmentPaths = <String, List<String>>{};
    if (rawAttachmentPaths is Map) {
      for (final entry in rawAttachmentPaths.entries) {
        if (entry.key is! String || entry.value is! List) continue;
        final paths = (entry.value as List)
            .whereType<String>()
            .where(_isRelativePath)
            .toList();
        if (paths.isNotEmpty) attachmentPaths[entry.key as String] = paths;
      }
    }

    DateTime? optionalDateWithDetail(String key) {
      final direct = optionalDate(key);
      if (direct != null) return direct;
      return DateTime.tryParse(details[key] ?? '');
    }

    final rawPrice = json['purchasePrice'];
    final purchasePrice = rawPrice is num ? rawPrice.toDouble() : null;
    final rawReminderDays = json['reminderDays'];
    final reminderDays = rawReminderDays is num && rawReminderDays >= 0
        ? rawReminderDays.toInt()
        : 30;
    final rawTags = json['tags'];

    return LifeItem(
      id: requiredString('id'),
      name: requiredString('name', allowEmpty: true),
      category: LifeCategoryKey.fromKey(requiredString('category')),
      quantity: optionalString('quantity'),
      unit: optionalString('unit'),
      brand: optionalString('brand'),
      purchasePlace: optionalString('purchasePlace'),
      purchaseDate: optionalDate('purchaseDate'),
      notes: optionalString('notes'),
      imageBase64: imageBase64,
      imageMimeType: optionalString('imageMimeType'),
      imagePaths: imagePaths,
      detailImagePaths: detailImagePaths,
      attachmentPaths: attachmentPaths,
      favorite: json['favorite'] == true,
      archived: json['archived'] == true,
      tags: rawTags is List ? rawTags.whereType<String>().toList() : const [],
      location: optionalString('location'),
      purchasePrice: purchasePrice,
      currency: optionalString('currency').isEmpty
          ? 'CNY'
          : optionalString('currency'),
      serialNumber: optionalString('serialNumber'),
      barcode: optionalString('barcode'),
      expiryDate: optionalDateWithDetail('expiryDate'),
      warrantyDate: optionalDateWithDetail('warrantyDate'),
      reminderDays: reminderDays,
      details: details,
      createdAt: optionalDate('createdAt') ?? DateTime.now(),
      updatedAt: optionalDate('updatedAt') ?? DateTime.now(),
    );
  }

  LifeItem copyWith({
    String? id,
    String? name,
    LifeCategory? category,
    String? quantity,
    String? unit,
    String? brand,
    String? purchasePlace,
    DateTime? purchaseDate,
    String? notes,
    String? imageBase64,
    String? imageMimeType,
    List<String>? imagePaths,
    Map<String, List<String>>? detailImagePaths,
    Map<String, List<String>>? attachmentPaths,
    bool? favorite,
    bool? archived,
    List<String>? tags,
    String? location,
    Object? purchasePrice = _unset,
    String? currency,
    String? serialNumber,
    String? barcode,
    DateTime? expiryDate,
    DateTime? warrantyDate,
    int? reminderDays,
    Map<String, String>? details,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => LifeItem(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    brand: brand ?? this.brand,
    purchasePlace: purchasePlace ?? this.purchasePlace,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    notes: notes ?? this.notes,
    imageBase64: imageBase64 ?? this.imageBase64,
    imageMimeType: imageMimeType ?? this.imageMimeType,
    imagePaths: imagePaths ?? this.imagePaths,
    detailImagePaths: detailImagePaths ?? this.detailImagePaths,
    attachmentPaths: attachmentPaths ?? this.attachmentPaths,
    favorite: favorite ?? this.favorite,
    archived: archived ?? this.archived,
    tags: tags ?? this.tags,
    location: location ?? this.location,
    purchasePrice: identical(purchasePrice, _unset)
        ? this.purchasePrice
        : purchasePrice as double?,
    currency: currency ?? this.currency,
    serialNumber: serialNumber ?? this.serialNumber,
    barcode: barcode ?? this.barcode,
    expiryDate: expiryDate ?? this.expiryDate,
    warrantyDate: warrantyDate ?? this.warrantyDate,
    reminderDays: reminderDays ?? this.reminderDays,
    details: details ?? this.details,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  static bool _isRelativePath(String value) =>
      value.isNotEmpty &&
      !value.startsWith('/') &&
      !value.contains('\\') &&
      !value.split('/').contains('..');

  static const _unset = Object();
}
