class LocalJsonFileStore {
  bool get isSupported => false;

  Future<String?> read() async => null;

  Future<void> write(String value) async {
    throw UnsupportedError('Web uses browser storage');
  }
}

LocalJsonFileStore createLocalJsonFileStore() => LocalJsonFileStore();
