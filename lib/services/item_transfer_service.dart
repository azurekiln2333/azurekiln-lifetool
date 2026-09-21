import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/life_item.dart';

class ItemTransferService {
  static const format = 'lifetool-item-backup';
  static const version = 1;

  static Uint8List encode(List<LifeItem> items) {
    final payload = {
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  }

  static List<LifeItem> decode(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['format'] != format || decoded['version'] != version) {
      throw const FormatException('Unsupported backup format');
    }
    final rawItems = decoded['items'];
    if (rawItems is! List) throw const FormatException('Backup items are missing');

    final ids = <String>{};
    final items = <LifeItem>[];
    for (final rawItem in rawItems) {
      if (rawItem is! Map) throw const FormatException('Invalid backup item');
      final item = LifeItem.fromJson(Map<String, dynamic>.from(rawItem));
      if (!ids.add(item.id)) throw const FormatException('Duplicate item id in backup');
      items.add(item);
    }
    return items;
  }

  static List<LifeItem> merge(List<LifeItem> existing, List<LifeItem> imported) {
    final merged = [...existing];
    final indexes = <String, int>{
      for (var index = 0; index < merged.length; index++) merged[index].id: index,
    };
    for (final item in imported) {
      final index = indexes[item.id];
      if (index == null) {
        indexes[item.id] = merged.length;
        merged.add(item);
      } else {
        merged[index] = item;
      }
    }
    return merged;
  }

  static Future<PlatformFile?> pickBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    return result?.files.single;
  }

  static Future<String?> saveBackup(Uint8List bytes) {
    final date = DateTime.now();
    final fileName = 'lifetool-backup-${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}.json';
    return FilePicker.platform.saveFile(
      fileName: fileName,
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
  }
}
