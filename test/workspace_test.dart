import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetool/data/local_json_file_store.dart';
import 'package:lifetool/data/workspace_repository.dart';
import 'package:lifetool/models/life_item.dart';
import 'package:lifetool/models/life_workspace.dart';
import 'package:lifetool/services/item_transfer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryFileStore extends LocalJsonFileStore {
  final files = <String, String>{};

  @override
  bool get isSupported => true;

  @override
  Future<String?> readFile(String fileName) async => files[fileName];

  @override
  Future<void> writeFile(String fileName, String value) async {
    files[fileName] = value;
  }
}

LifeItem _item(String id) => LifeItem(
  id: id,
  name: 'Item $id',
  category: LifeCategory.housing,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 2),
);

void main() {
  test('workspace models round-trip typed child records', () {
    final vehicle = Vehicle(
      id: 'vehicle-1',
      name: 'Family car',
      odometer: 12000,
      fuelEntries: [
        VehicleFuelEntry(
          id: 'fuel-1',
          vehicleId: 'vehicle-1',
          date: DateTime.utc(2026, 1, 2),
          quantity: 30,
          unit: 'L',
          amount: 240,
          currency: 'CNY',
        ),
      ],
      documents: [
        VehicleDocument(
          id: 'document-1',
          vehicleId: 'vehicle-1',
          kind: 'insurance',
          expiryDate: DateTime.utc(2027, 1, 2),
        ),
      ],
    );
    final workspace = LifeWorkspace(
      items: [_item('item-1')],
      homes: [
        HomeRecord(
          id: 'home-1',
          name: 'Apartment',
          assets: [
            HomeAsset(id: 'asset-1', homeId: 'home-1', name: 'Boiler'),
          ],
        ),
      ],
      vehicles: [vehicle],
      plants: [
        PlantRecord(
          id: 'plant-1',
          name: 'Basil',
          wateringIntervalDays: 3,
          careHistory: [
            PlantCareEvent(
              id: 'care-1',
              plantId: 'plant-1',
              kind: 'water',
              date: DateTime.utc(2026, 1, 3),
            ),
          ],
        ),
      ],
      tasks: [
        LifeTask(
          id: 'task-1',
          title: 'Inspect car',
          domain: 'vehicle',
          linkedId: 'vehicle-1',
          repeatRule: 'monthly:2',
        ),
      ],
    );

    final decoded = LifeWorkspace.fromJson(workspace.toJson());
    expect(decoded.items.single.id, 'item-1');
    expect(decoded.homes.single.assets.single.name, 'Boiler');
    expect(decoded.vehicles.single.fuelEntries.single.unit, 'L');
    expect(decoded.vehicles.single.documents.single.kind, 'insurance');
    expect(decoded.plants.single.careHistory.single.kind, 'water');
    expect(decoded.tasks.single.repeatRule, 'monthly:2');
  });

  test('workspace loader prefers canonical file and migrates legacy items', () async {
    final files = _MemoryFileStore();
    final preferences = await _mockPreferences({
      WorkspaceRepository.legacyItemsKey: jsonEncode([_item('preference').toJson()]),
    });
    final repository = WorkspaceRepository(
      fileStore: files,
      preferences: preferences,
    );

    final migrated = await repository.loadWorkspace();
    expect(migrated.items.single.id, 'preference');
    expect(migrated.migration?['source'], WorkspaceRepository.legacyItemsKey);
    expect(files.files.containsKey('workspace.json'), isTrue);

    files.files['workspace.json'] = jsonEncode(
      LifeWorkspace(items: [_item('canonical')]).toJson(),
    );
    final canonicalRepository = WorkspaceRepository(
      fileStore: files,
      preferences: preferences,
    );
    expect((await canonicalRepository.loadWorkspace()).items.single.id, 'canonical');
  });

  test('legacy item-only JSON envelope remains readable', () async {
    final files = _MemoryFileStore();
    files.files['items.json'] = jsonEncode({
      'format': 'lifetool-item-backup',
      'version': 1,
      'items': [_item('legacy').toJson()],
    });
    final workspace = await WorkspaceRepository(fileStore: files).loadWorkspace();
    expect(workspace.items.single.id, 'legacy');
    expect(workspace.homes, isEmpty);
    expect(workspace.vehicles, isEmpty);
  });

  test('workspace archive round-trips authoritative and compatibility payloads', () async {
    final workspace = LifeWorkspace(
      items: [_item('item-1')],
      tasks: [LifeTask(id: 'task-1', title: 'Task')],
    );
    final archive = await ItemTransferService.encodeArchive(workspace);
    final decoded = ItemTransferService.decodeArchive(archive);

    expect(decoded.workspace?.tasks.single.id, 'task-1');
    expect(decoded.items.single.id, 'item-1');
    expect(decoded.resources, isEmpty);
  });

  test('archive rejects unsafe resource paths and checksum changes', () async {
    final unsafe = Archive()
      ..addFile(ArchiveFile('backup.json', 0, <int>[]))
      ..addFile(ArchiveFile('images/../escape.png', 1, [1]));
    expect(
      () => ItemTransferService.decodeArchive(
        Uint8List.fromList(ZipEncoder().encode(unsafe)),
      ),
      throwsFormatException,
    );

    final archive = await ItemTransferService.encodeArchive(
      LifeWorkspace(items: [_item('checksum')]),
    );
    final decodedArchive = ZipDecoder().decodeBytes(archive);
    final manifest = decodedArchive.findFile('manifest.json')!;
    final value = jsonDecode(utf8.decode(manifest.readBytes()!)) as Map;
    final checksums = Map<String, dynamic>.from(value['checksums'] as Map);
    checksums['backup.json'] = '0' * 64;
    final replacement = utf8.encode(
      jsonEncode({...Map<String, dynamic>.from(value), 'checksums': checksums}),
    );
    final tampered = Archive();
    for (final file in decodedArchive) {
      if (!file.isFile || file.name == 'manifest.json') continue;
      tampered.addFile(file);
    }
    tampered.addFile(ArchiveFile('manifest.json', replacement.length, replacement));
    expect(
      () => ItemTransferService.decodeArchive(
        Uint8List.fromList(ZipEncoder().encode(tampered)),
      ),
      throwsFormatException,
    );
  });

  test('old item-only manifest remains readable', () {
    final backup = ItemTransferService.encode([_item('old-archive')]);
    final manifest = utf8.encode(
      jsonEncode({
        'format': ItemTransferService.format,
        'version': ItemTransferService.version,
        'resourceCount': 0,
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', backup.length, backup))
      ..addFile(ArchiveFile('manifest.json', manifest.length, manifest));

    final decoded = ItemTransferService.decodeArchive(
      Uint8List.fromList(ZipEncoder().encode(archive)),
    );
    expect(decoded.items.single.id, 'old-archive');
  });
}

Future<SharedPreferences> _mockPreferences(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}
