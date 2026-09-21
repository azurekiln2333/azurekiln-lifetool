import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models/life_item.dart';

class ImageAssetStore {
  const ImageAssetStore();

  bool get isSupported => true;

  Future<Directory> _appDirectory() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final directory = Directory('${supportDirectory.path}${Platform.pathSeparator}lifetool');
    await directory.create(recursive: true);
    return directory;
  }

  Future<Directory> _imagesDirectory() async {
    final appDirectory = await _appDirectory();
    final directory = Directory('${appDirectory.path}${Platform.pathSeparator}images');
    await directory.create(recursive: true);
    return directory;
  }

  String _extension(String? originalName) {
    final extension = originalName?.split('.').last.toLowerCase().trim();
    const allowed = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'heic', 'bmp'};
    return allowed.contains(extension) ? extension! : 'jpg';
  }

  String _safePart(String value) => value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  Future<String> saveBytes({
    required String itemId,
    required Uint8List bytes,
    String? originalName,
    String? role,
  }) async {
    final directory = await _imagesDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final safeId = _safePart(itemId);
    final safeRole = role == null ? '' : '-${_safePart(role)}';
    final name = '$safeId$safeRole-$stamp.${_extension(originalName)}';
    final file = File('${directory.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes, flush: true);
    return 'images/$name';
  }

  Future<File?> _fileFor(String relativePath) async {
    if (!_isSafeRelativePath(relativePath)) return null;
    final appDirectory = await _appDirectory();
    final file = File('${appDirectory.path}${Platform.pathSeparator}${relativePath.replaceAll('/', Platform.pathSeparator)}');
    final root = '${appDirectory.path}${Platform.pathSeparator}';
    if (!file.path.startsWith(root)) return null;
    return file;
  }

  Future<Uint8List?> readBytes(String relativePath) async {
    final file = await _fileFor(relativePath);
    if (file == null || !await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<int?> sizeOf(String relativePath) async {
    final file = await _fileFor(relativePath);
    if (file == null || !await file.exists()) return null;
    return (await file.stat()).size;
  }

  Future<String?> absolutePath(String relativePath) async =>
      (await _fileFor(relativePath))?.path;

  Future<String?> applicationDirectoryPath() async => (await _appDirectory()).path;

  Future<String> stageBackup(Uint8List bytes, String fileName) async {
    final appDirectory = await _appDirectory();
    final backupDirectory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}backups',
    );
    await backupDirectory.create(recursive: true);
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_');
    final file = File(
      '${backupDirectory.path}${Platform.pathSeparator}$safeName',
    );
    await file.writeAsBytes(bytes, flush: true);
    return 'backups/$safeName';
  }

  Future<List<String>> migrateLegacyItems(List<LifeItem> items) async {
    final migrated = <String>[];
    for (final item in items) {
      if (item.imageBase64.isEmpty || item.imagePaths.isNotEmpty) continue;
      try {
        final path = await saveBytes(
          itemId: item.id,
          bytes: base64Decode(item.imageBase64),
          originalName: 'legacy.${item.imageMimeType.split('/').last}',
          role: 'image',
        );
        migrated.add(path);
      } on Object {
        // A malformed legacy image remains available through imageBase64.
      }
    }
    return migrated;
  }

  Future<void> deletePaths(Iterable<String> paths) async {
    for (final path in paths) {
      final file = await _fileFor(path);
      if (file != null && await file.exists()) await file.delete();
    }
  }

  static bool _isSafeRelativePath(String value) =>
      (value.startsWith('images/') || value.startsWith('backups/')) &&
      !value.contains('\\') &&
      !value.split('/').contains('..') &&
      value.split('/').length == 2;
}

const imageAssetStore = ImageAssetStore();
