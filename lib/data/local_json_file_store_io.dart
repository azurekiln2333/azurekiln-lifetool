import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LocalJsonFileStore {
  bool get isSupported => true;

  Future<File> _itemsFile() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final appDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}lifetool',
    );
    await appDirectory.create(recursive: true);
    return File('${appDirectory.path}${Platform.pathSeparator}items.json');
  }

  Future<String?> read() async {
    final file = await _itemsFile();
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  Future<void> write(String value) async {
    final file = await _itemsFile();
    await file.writeAsString(value, flush: true);
  }
}

LocalJsonFileStore createLocalJsonFileStore() => LocalJsonFileStore();
