class LocalJsonFileStore {
  bool get isSupported => false;

  Future<String?> readFile(String fileName) async => null;

  Future<void> writeFile(String fileName, String value) async {
    throw UnsupportedError('File storage is not supported on this platform');
  }

  Future<String?> read() async => null;

  Future<void> write(String value) async {
    throw UnsupportedError('File storage is not supported on this platform');
  }

  Future<String?> readWorkspace() => readFile('workspace.json');

  Future<void> writeWorkspace(String value) => writeFile('workspace.json', value);

  Future<String?> readItems() => readFile('items.json');

  Future<void> writeItems(String value) => writeFile('items.json', value);
}

LocalJsonFileStore createLocalJsonFileStore() => LocalJsonFileStore();
