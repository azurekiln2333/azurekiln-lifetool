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
      'details': details,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
    if (imageBase64.isNotEmpty) value['imageBase64'] = imageBase64;
    return value;
  }

  factory LifeItem.fromJson(Map<String, dynamic> json) {
    String requiredString(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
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

    return LifeItem(
      id: requiredString('id'),
      name: requiredString('name'),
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
    details: details ?? this.details,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  static bool _isRelativePath(String value) =>
      value.isNotEmpty &&
      !value.startsWith('/') &&
      !value.contains('\\') &&
      !value.split('/').contains('..');
}
