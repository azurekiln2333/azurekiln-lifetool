import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LocalJsonFileStore {
  bool get isSupported => true;

  Future<Directory> _appDirectory() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final appDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}lifetool',
    );
    await appDirectory.create(recursive: true);
    return appDirectory;
  }

  Future<File> _file(String fileName) async {
    if (fileName.contains('/') || fileName.contains('\\') || fileName.contains('..')) {
      throw ArgumentError.value(fileName, 'fileName');
    }
    final appDirectory = await _appDirectory();
    return File('${appDirectory.path}${Platform.pathSeparator}$fileName');
  }

  Future<String?> readFile(String fileName) async {
    final file = await _file(fileName);
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  Future<void> writeFile(String fileName, String value) async {
    final file = await _file(fileName);
    final temporary = File('${file.path}.tmp-${DateTime.now().microsecondsSinceEpoch}');
    await temporary.writeAsString(value, flush: true);
    File? backup;
    try {
      if (await file.exists()) {
        backup = File('${file.path}.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
      }
      await temporary.rename(file.path);
      if (backup != null && await backup.exists()) await backup.delete();
    } on Object {
      if (await temporary.exists()) await temporary.delete();
      if (backup != null && await backup.exists() && !await file.exists()) {
        await backup.rename(file.path);
      }
      rethrow;
    }
  }

  Future<String?> read() => readFile('items.json');

  Future<void> write(String value) => writeFile('items.json', value);

  Future<String?> readWorkspace() => readFile('workspace.json');

  Future<void> writeWorkspace(String value) => writeFile('workspace.json', value);

  Future<String?> readItems() => readFile('items.json');

  Future<void> writeItems(String value) => writeFile('items.json', value);
}

LocalJsonFileStore createLocalJsonFileStore() => LocalJsonFileStore();
