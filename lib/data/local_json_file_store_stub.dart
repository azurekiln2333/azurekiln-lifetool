class LocalJsonFileStore {
  bool get isSupported => false;

  Future<String?> read() async => null;

  Future<void> write(String value) async {
    throw UnsupportedError('File storage is not supported on this platform');
  }
}

LocalJsonFileStore createLocalJsonFileStore() => LocalJsonFileStore();
