import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/life_item.dart';
import 'image_asset_store.dart';
import 'image_picker_service.dart';

class ImportedBackup {
  const ImportedBackup(this.items, this.resources);

  final List<LifeItem> items;
  final Map<String, Uint8List> resources;
}

class ItemTransferService {
  static const format = 'lifetool-item-backup';
  static const version = 2;

  static Uint8List encode(List<LifeItem> items) {
    final payload = {
      'format': format,
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  }

  static List<LifeItem> decode(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['format'] != format) {
      throw const FormatException('Unsupported backup format');
    }
    final rawItems = decoded['items'];
    if (rawItems is! List) throw const FormatException('Backup items are missing');
    return _decodeItems(rawItems);
  }

  static Future<Uint8List> encodeArchive(List<LifeItem> items) async {
    final archive = Archive();
    final itemBytes = utf8.encode(
      jsonEncode({
        'format': format,
        'version': version,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'items': items.map((item) => item.toJson()).toList(),
      }),
    );
    archive.addFile(ArchiveFile('backup.json', itemBytes.length, itemBytes));

    final resourcePaths = <String>{};
    for (final item in items) {
      resourcePaths.addAll(item.imagePaths);
      for (final paths in item.detailImagePaths.values) {
        resourcePaths.addAll(paths);
      }
      for (final paths in item.attachmentPaths.values) {
        resourcePaths.addAll(paths);
      }
    }
    for (final path in resourcePaths) {
      final bytes = await imageAssetStore.readBytes(path);
      if (bytes != null) archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    final manifest = utf8.encode(
      jsonEncode({
        'format': format,
        'version': version,
        'resourceCount': resourcePaths.length,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
    archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static ImportedBackup decodeArchive(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    ArchiveFile? backupFile;
    final resources = <String, Uint8List>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      final name = file.name.replaceAll('\\', '/');
      if (name == 'backup.json' || name == 'items.json') {
        backupFile = file;
      } else if (_isSafeResourcePath(name)) {
        resources[name] = file.readBytes() ?? Uint8List(0);
      }
    }
    if (backupFile == null) throw const FormatException('Backup JSON is missing');
    final decoded = jsonDecode(utf8.decode(backupFile.readBytes() ?? Uint8List(0)));
    if (decoded is! Map || decoded['format'] != format) {
      throw const FormatException('Unsupported backup format');
    }
    final rawItems = decoded['items'];
    if (rawItems is! List) throw const FormatException('Backup items are missing');
    return ImportedBackup(_decodeItems(rawItems), resources);
  }

  static Future<List<LifeItem>> restoreResources(ImportedBackup backup) async {
    final restored = <LifeItem>[];
    for (final item in backup.items) {
      var imagePaths = await _restorePaths(
        item.id,
        item.imagePaths,
        backup.resources,
        role: 'image',
      );
      var imageBase64 = item.imageBase64;
      if (imagePaths.isEmpty && imageBase64.isNotEmpty) {
        try {
          imagePaths = [
            await imageAssetStore.saveBytes(
              itemId: item.id,
              bytes: base64Decode(imageBase64),
              originalName: 'legacy.${item.imageMimeType.split('/').last}',
              role: 'image',
            ),
          ];
          imageBase64 = '';
        } on Object {
          // Keep the legacy payload when resource storage is unavailable.
        }
      }
      final detailImagePaths = <String, List<String>>{};
      for (final entry in item.detailImagePaths.entries) {
        final paths = await _restorePaths(
          item.id,
          entry.value,
          backup.resources,
          role: entry.key,
        );
        if (paths.isNotEmpty) detailImagePaths[entry.key] = paths;
      }
      final attachmentPaths = <String, List<String>>{};
      for (final entry in item.attachmentPaths.entries) {
        final paths = await _restorePaths(
          item.id,
          entry.value,
          backup.resources,
          role: entry.key,
        );
        if (paths.isNotEmpty) attachmentPaths[entry.key] = paths;
      }
      restored.add(
        item.copyWith(
          imagePaths: imagePaths,
          detailImagePaths: detailImagePaths,
          attachmentPaths: attachmentPaths,
          imageBase64: imageBase64,
        ),
      );
    }
    return restored;
  }

  static Future<List<String>> _restorePaths(
    String itemId,
    List<String> paths,
    Map<String, Uint8List> resources, {
    required String role,
  }) async {
    final restored = <String>[];
    for (final path in paths) {
      final bytes = resources[path];
      if (bytes == null) continue;
      restored.add(
        await imageAssetStore.saveBytes(
          itemId: itemId,
          bytes: bytes,
          originalName: path,
          role: role,
        ),
      );
    }
    return restored;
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

  static Future<PickedDocument?> pickBackup() => ImagePickerService.pickBackup();

  static Future<bool> saveBackup(List<LifeItem> items) async {
    final bytes = await encodeArchive(items);
    final date = DateTime.now();
    final fileName = 'lifetool-backup-${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}-${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}.zip';
    final stagedPath = await imageAssetStore.stageBackup(bytes, fileName);
    final exportBytes = stagedPath == null
        ? bytes
        : await imageAssetStore.readBytes(stagedPath) ?? bytes;
    try {
      return await ImagePickerService.saveBackup(exportBytes, fileName);
    } finally {
      if (stagedPath != null) await imageAssetStore.deletePaths([stagedPath]);
    }
  }

  static List<LifeItem> _decodeItems(List<dynamic> rawItems) {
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

  static bool _isSafeResourcePath(String path) =>
      path.startsWith('images/') &&
      !path.contains('\\') &&
      !path.split('/').contains('..') &&
      path.split('/').length == 2;
}
