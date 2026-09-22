import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/life_item.dart';
import '../models/life_workspace.dart';
import 'image_asset_store.dart';
import 'image_picker_service.dart';

class ImportedBackup {
  const ImportedBackup(this.items, this.resources, {this.workspace});

  final List<LifeItem> items;
  final Map<String, Uint8List> resources;
  final LifeWorkspace? workspace;

  LifeWorkspace get asWorkspace => workspace ?? LifeWorkspace(items: items);
}

class ItemTransferService {
  static const format = 'lifetool-item-backup';
  static const version = 2;
  static const archiveFormat = 'lifetool-archive';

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
    if (rawItems is! List) {
      throw const FormatException('Backup items are missing');
    }
    return _decodeItems(rawItems);
  }

  static Future<Uint8List> encodeArchive(Object source) async {
    final workspace = source is LifeWorkspace
        ? source
        : LifeWorkspace(items: List<LifeItem>.from(source as List));
    final archive = Archive();
    final backupBytes = encode(workspace.items);
    final workspaceBytes = Uint8List.fromList(
      utf8.encode(jsonEncode(workspace.toJson())),
    );
    final resources = <String, Uint8List>{};
    for (final path in _workspaceResourcePaths(workspace)) {
      final bytes = await imageAssetStore.readBytes(path);
      if (bytes != null) resources[path] = bytes;
    }

    archive.addFile(ArchiveFile('backup.json', backupBytes.length, backupBytes));
    archive.addFile(
      ArchiveFile('workspace.json', workspaceBytes.length, workspaceBytes),
    );
    for (final entry in resources.entries) {
      archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
    }

    final checksums = <String, String>{
      'backup.json': _sha256(backupBytes),
      'workspace.json': _sha256(workspaceBytes),
      for (final entry in resources.entries) entry.key: _sha256(entry.value),
    };
    final byteSizes = <String, int>{
      'backup.json': backupBytes.length,
      'workspace.json': workspaceBytes.length,
      for (final entry in resources.entries) entry.key: entry.value.length,
    };
    final manifest = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': archiveFormat,
          'version': 1,
          'entryCount': checksums.length + 1,
          'resourceCount': resources.length,
          'byteSizes': byteSizes,
          'checksums': checksums,
          'exportedAt': DateTime.now().toUtc().toIso8601String(),
        }),
      ),
    );
    archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static Future<Uint8List> encodeWorkspaceArchive(
    LifeWorkspace workspace,
  ) => encodeArchive(workspace);

  static ImportedBackup decodeArchive(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final names = <String>{};
    final files = <String, Uint8List>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      final name = file.name;
      if (!names.add(name)) {
        throw const FormatException('Duplicate archive entry');
      }
      if (!_isAllowedArchivePath(name)) {
        throw const FormatException('Unsafe archive path');
      }
      files[name] = file.readBytes() ?? Uint8List(0);
    }

    final manifest = _decodeManifest(files['manifest.json']);
    if (manifest != null) _validateManifest(manifest, files);

    final workspace = _decodeWorkspace(files['workspace.json']);
    final itemBytes = files['backup.json'] ?? files['items.json'];
    LifeWorkspace? fallbackWorkspace;
    List<LifeItem>? items;
    if (itemBytes != null) {
      final decoded = jsonDecode(utf8.decode(itemBytes));
      if (decoded is! Map || decoded['format'] != format) {
        if (workspace == null) {
          throw const FormatException('Unsupported backup format');
        }
      } else {
        final rawItems = decoded['items'];
        if (rawItems is! List) {
          throw const FormatException('Backup items are missing');
        }
        items = _decodeItems(rawItems);
        fallbackWorkspace = LifeWorkspace(items: items);
      }
    }
    final effectiveWorkspace = workspace ?? fallbackWorkspace;
    if (effectiveWorkspace == null) {
      throw const FormatException('Backup JSON is missing');
    }
    return ImportedBackup(
      effectiveWorkspace.items,
      {
        for (final entry in files.entries)
          if (entry.key.startsWith('images/')) entry.key: entry.value,
      },
      workspace: workspace,
    );
  }

  static Future<LifeWorkspace> restoreWorkspace(ImportedBackup backup) async {
    final workspace = backup.asWorkspace;
    final pathMap = <String, String>{};
    for (final path in _workspaceResourcePaths(workspace)) {
      if (!backup.resources.containsKey(path)) pathMap[path] = '';
    }
    for (final entry in backup.resources.entries) {
      pathMap[entry.key] = await imageAssetStore.saveBytes(
        itemId: 'workspace-import',
        bytes: entry.value,
        originalName: entry.key,
        role: 'import',
      );
    }
    final rewritten = _rewritePaths(workspace.toJson(), pathMap);
    return LifeWorkspace.fromJson(rewritten);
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

  static LifeWorkspace mergeWorkspace(
    LifeWorkspace existing,
    LifeWorkspace imported,
  ) => existing.copyWith(
    items: merge(existing.items, imported.items),
    homes: _mergeById(existing.homes, imported.homes),
    vehicles: _mergeById(existing.vehicles, imported.vehicles),
    plants: _mergeById(existing.plants, imported.plants),
    tasks: _mergeById(existing.tasks, imported.tasks),
  );

  static Future<PickedDocument?> pickBackup() => ImagePickerService.pickBackup();

  static Future<bool> saveBackup(List<LifeItem> items) async =>
      _saveArchive(LifeWorkspace(items: items));

  static Future<bool> saveWorkspaceBackup(LifeWorkspace workspace) =>
      _saveArchive(workspace);

  static Future<bool> _saveArchive(LifeWorkspace workspace) async {
    final bytes = await encodeArchive(workspace);
    final date = DateTime.now();
    final fileName =
        'lifetool-backup-${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}-${date.hour.toString().padLeft(2, '0')}${date.minute.toString().padLeft(2, '0')}.zip';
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
      if (!ids.add(item.id)) {
        throw const FormatException('Duplicate item id in backup');
      }
      items.add(item);
    }
    return items;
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

  static Set<String> _workspaceResourcePaths(LifeWorkspace workspace) {
    final paths = <String>{};
    void add(Object? value) {
      if (value is String && value.isNotEmpty) {
        if (!_isSafeResourcePath(value)) {
          throw const FormatException('Unsafe resource path');
        }
        paths.add(value);
      }
    }

    void addJson(Object? value) {
      if (value is Map) {
        for (final entry in value.entries) {
          if (entry.key == 'imagePaths' ||
            entry.key == 'detailImagePaths' ||
              entry.key == 'attachmentPaths') {
            if (entry.value is Iterable) {
              for (final path in entry.value) {
                add(path);
              }
            } else if (entry.value is Map) {
              for (final values in (entry.value as Map).values) {
                if (values is Iterable) {
                  for (final path in values) {
                    add(path);
                  }
                }
              }
            }
          } else {
            addJson(entry.value);
          }
        }
      } else if (value is Iterable) {
        for (final entry in value) {
          addJson(entry);
        }
      }
    }

    addJson(workspace.toJson());
    return paths;
  }

  static Map<String, dynamic> _rewritePaths(
    Map<String, dynamic> value,
    Map<String, String> pathMap,
  ) {
    dynamic rewrite(dynamic current) {
      if (current is String) return pathMap[current] ?? current;
      if (current is List) return current.map(rewrite).toList();
      if (current is Map) {
        return <String, dynamic>{
          for (final entry in current.entries)
            if (entry.key is String) entry.key as String: rewrite(entry.value),
        };
      }
      return current;
    }

    return Map<String, dynamic>.from(rewrite(value) as Map);
  }

  static LifeWorkspace? _decodeWorkspace(Uint8List? bytes) {
    if (bytes == null) return null;
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['format'] != lifeWorkspaceFormat) return null;
    return LifeWorkspace.fromJson(Map<String, dynamic>.from(decoded));
  }

  static Map<String, dynamic>? _decodeManifest(Uint8List? bytes) {
    if (bytes == null) return null;
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is Map && decoded['format'] == format) {
      // Item-only archives used a resource-count-only manifest. It is kept
      // readable, but the workspace manifest is the checksum-bearing format.
      return null;
    }
    if (decoded is! Map || decoded['format'] != archiveFormat) {
      throw const FormatException('Unsupported archive manifest');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static void _validateManifest(
    Map<String, dynamic> manifest,
    Map<String, Uint8List> files,
  ) {
    final checksums = manifest['checksums'];
    final byteSizes = manifest['byteSizes'];
    if (checksums is! Map || byteSizes is! Map) {
      throw const FormatException('Archive manifest checksums are missing');
    }
    for (final entry in checksums.entries) {
      if (entry.key is! String || entry.value is! String) {
        throw const FormatException('Invalid archive checksum');
      }
      final path = entry.key as String;
      final bytes = files[path];
      if (bytes == null || _sha256(bytes) != entry.value) {
        throw const FormatException('Archive checksum mismatch');
      }
      if (byteSizes[path] != bytes.length) {
        throw const FormatException('Archive byte size mismatch');
      }
    }
    final expectedFiles = checksums.keys.whereType<String>().toSet();
    final actualFiles = files.keys.where((path) => path != 'manifest.json').toSet();
    if (!expectedFiles.containsAll(actualFiles) ||
        !actualFiles.containsAll(expectedFiles) ||
        manifest['entryCount'] is! num ||
        (manifest['entryCount'] as num).toInt() != files.length ||
        manifest['resourceCount'] is! num ||
        (manifest['resourceCount'] as num).toInt() !=
            files.keys.where((path) => path.startsWith('images/')).length) {
      throw const FormatException('Archive resource count mismatch');
    }
  }

  static bool _isAllowedArchivePath(String path) {
    if (path == 'backup.json' ||
        path == 'items.json' ||
        path == 'workspace.json' ||
        path == 'manifest.json') {
      return true;
    }
    return _isSafeResourcePath(path);
  }

  static bool _isSafeResourcePath(String path) {
    final parts = path.split('/');
    return parts.length == 2 &&
        parts.first == 'images' &&
        parts.last.isNotEmpty &&
        parts.last != '.' &&
        parts.last != '..' &&
        !path.startsWith('/') &&
        !path.contains('\\');
  }

  static List<T> _mergeById<T>(List<T> existing, List<T> imported) {
    final merged = [...existing];
    final indexes = <String, int>{
      for (var index = 0; index < merged.length; index++)
        ((merged[index] as dynamic).id as String): index,
    };
    for (final value in imported) {
      final id = (value as dynamic).id as String;
      final index = indexes[id];
      if (index == null) {
        indexes[id] = merged.length;
        merged.add(value);
      } else {
        merged[index] = value;
      }
    }
    return merged;
  }

  static String _sha256(Uint8List input) {
    const initial = <int>[
      0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
      0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    ];
    const constants = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b,
      0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01,
      0x243185be, 0x550c7dcf, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7,
      0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
      0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152,
      0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
      0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
      0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
      0xa2bfe8a1, 0xa81a664d, 0xc24b8b70, 0xc76c51a3, 0xd192e819,
      0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08,
      0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f,
      0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
      0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];
    final bytes = <int>[...input, 0x80];
    while (bytes.length % 64 != 56) {
      bytes.add(0);
    }
    final bitLength = input.length * 8;
    for (var shift = 56; shift >= 0; shift -= 8) {
      bytes.add((bitLength >> shift) & 0xff);
    }
    final hash = [...initial];
    int rotateRight(int value, int amount) =>
        ((value >>> amount) | (value << (32 - amount))) & 0xffffffff;
    int add32(Iterable<int> values) =>
        values.fold<int>(0, (sum, value) => (sum + value) & 0xffffffff);
    for (var offset = 0; offset < bytes.length; offset += 64) {
      final words = List<int>.filled(64, 0);
      for (var i = 0; i < 16; i++) {
        final start = offset + i * 4;
        words[i] = (bytes[start] << 24) |
            (bytes[start + 1] << 16) |
            (bytes[start + 2] << 8) |
            bytes[start + 3];
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotateRight(words[i - 15], 7) ^
            rotateRight(words[i - 15], 18) ^ (words[i - 15] >>> 3);
        final s1 = rotateRight(words[i - 2], 17) ^
            rotateRight(words[i - 2], 19) ^ (words[i - 2] >>> 10);
        words[i] = add32([words[i - 16], s0, words[i - 7], s1]);
      }
      var a = hash[0], b = hash[1], c = hash[2], d = hash[3];
      var e = hash[4], f = hash[5], g = hash[6], h = hash[7];
      for (var i = 0; i < 64; i++) {
        final s1 = rotateRight(e, 6) ^ rotateRight(e, 11) ^ rotateRight(e, 25);
        final choose = (e & f) ^ ((~e) & g);
        final temp1 = add32([h, s1, choose, constants[i], words[i]]);
        final s0 = rotateRight(a, 2) ^ rotateRight(a, 13) ^ rotateRight(a, 22);
        final majority = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = add32([s0, majority]);
        h = g; g = f; f = e; e = add32([d, temp1]);
        d = c; c = b; b = a; a = add32([temp1, temp2]);
      }
      hash[0] = add32([hash[0], a]); hash[1] = add32([hash[1], b]);
      hash[2] = add32([hash[2], c]); hash[3] = add32([hash[3], d]);
      hash[4] = add32([hash[4], e]); hash[5] = add32([hash[5], f]);
      hash[6] = add32([hash[6], g]); hash[7] = add32([hash[7], h]);
    }
    return hash.map((value) => value.toRadixString(16).padLeft(8, '0')).join();
  }
}
