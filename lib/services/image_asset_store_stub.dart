import 'dart:typed_data';

import '../models/life_item.dart';

class ImageAssetStore {
  const ImageAssetStore();

  bool get isSupported => false;

  Future<String> saveBytes({
    required String itemId,
    required Uint8List bytes,
    String? originalName,
    String? role,
  }) => throw UnsupportedError('Image storage is not supported');

  Future<Uint8List?> readBytes(String relativePath) async => null;

  Future<int?> sizeOf(String relativePath) async => null;

  Future<String?> absolutePath(String relativePath) async => null;

  Future<String?> applicationDirectoryPath() async => null;

  Future<String?> stageBackup(Uint8List bytes, String fileName) async => null;

  Future<List<LifeItem>> migrateLegacyItems(List<LifeItem> items) async => items;

  Future<void> deletePaths(Iterable<String> paths) async {}
}

const imageAssetStore = ImageAssetStore();
