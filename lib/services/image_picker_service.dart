import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PickedImage {
  const PickedImage(this.bytes, this.name);

  final Uint8List bytes;
  final String? name;

  String? get extension {
    final value = name?.split('.').last.trim().toLowerCase();
    return value == null || value == name || value.isEmpty ? null : value;
  }
}

class PickedDocument {
  const PickedDocument(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

class ImagePickerService {
  static const _ohosChannel = MethodChannel('lifetool/huawei_photo_picker');

  static Future<PickedImage?> pickImage() async {
    final images = await pickImages();
    return images.isEmpty ? null : images.first;
  }

  static Future<List<PickedImage>> pickImages() async {
    if (defaultTargetPlatform == TargetPlatform.ohos) {
      final result = await _ohosChannel.invokeMethod<List<dynamic>>(
        'pickImages',
      );
      if (result == null) return [];
      return result.map(_decodeImage).toList();
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null) return [];
    return result.files.map((file) {
      final bytes = file.bytes;
      if (bytes == null) {
        throw const FormatException('File picker returned no image data');
      }
      return PickedImage(bytes, file.name);
    }).toList();
  }

  static PickedImage _decodeImage(dynamic value) {
    if (value is! Map) throw const FormatException('Invalid OHOS image data');
    final rawBytes = value['bytes'];
    final bytes = switch (rawBytes) {
      Uint8List data => data,
      List<int> data => Uint8List.fromList(data),
      _ => throw const FormatException('OHOS picker returned no image data'),
    };
    return PickedImage(bytes, value['name'] as String?);
  }

  static Future<PickedDocument?> pickBackup() async {
    if (defaultTargetPlatform == TargetPlatform.ohos) {
      final result = await _ohosChannel.invokeMethod<Map<dynamic, dynamic>>(
        'pickBackup',
      );
      if (result == null) return null;
      final rawBytes = result['bytes'];
      final bytes = rawBytes is Uint8List
          ? rawBytes
          : rawBytes is List<int>
          ? Uint8List.fromList(rawBytes)
          : throw const FormatException('OHOS picker returned no backup data');
      return PickedDocument(bytes, result['name'] as String? ?? 'backup.zip');
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'json'],
      withData: true,
    );
    final file = result?.files.single;
    if (file == null || file.bytes == null) return null;
    return PickedDocument(file.bytes!, file.name);
  }

  static Future<bool> saveBackup(Uint8List bytes, String fileName) async {
    if (defaultTargetPlatform == TargetPlatform.ohos) {
      await _ohosChannel.invokeMethod<void>('saveBackup', {
        'bytes': bytes,
        'name': fileName,
      });
      return true;
    }
    final path = await FilePicker.platform.saveFile(
      fileName: fileName,
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    return path != null;
  }
}
