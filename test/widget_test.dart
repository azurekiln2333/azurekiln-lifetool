import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetool/data/item_repository.dart';
import 'package:lifetool/main.dart';
import 'package:lifetool/models/life_item.dart';
import 'package:lifetool/services/item_transfer_service.dart';
import 'package:lifetool/services/item_insights.dart';

class _MemoryItemRepository implements ItemRepository {
  _MemoryItemRepository([List<LifeItem>? initial]) : items = [...?initial];

  List<LifeItem> items;

  @override
  Future<List<LifeItem>> loadItems() async => [...items];

  @override
  Future<void> saveItems(List<LifeItem> next) async => items = [...next];
}

class _FailingItemRepository implements ItemRepository {
  @override
  Future<List<LifeItem>> loadItems() async =>
      throw StateError('storage unavailable');

  @override
  Future<void> saveItems(List<LifeItem> items) async {}
}

void main() {
  test('item backup round-trips fields and images', () {
    final item = LifeItem(
      id: 'medicine-1',
      name: '常用药',
      category: LifeCategory.food,
      imageBase64: 'aGVsbG8=',
      imageMimeType: 'image/png',
      details: {
        'kind': 'medicine',
        'productionDate': '2026-01-01T00:00:00.000Z',
        'instructions': '饭后使用',
      },
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 2),
    );

    final decoded = ItemTransferService.decode(
      ItemTransferService.encode([item]),
    );

    expect(decoded.single.id, item.id);
    expect(decoded.single.imageBase64, item.imageBase64);
    expect(decoded.single.details['instructions'], '饭后使用');
  });

  test('backup merge updates stable ids and appends new items', () {
    final original = LifeItem(
      id: 'one',
      name: '旧名称',
      category: LifeCategory.housing,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
    final updated = LifeItem(
      id: 'one',
      name: '新名称',
      category: LifeCategory.housing,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026, 2),
    );
    final added = LifeItem(
      id: 'two',
      name: '新增物品',
      category: LifeCategory.travel,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    final merged = ItemTransferService.merge([original], [updated, added]);

    expect(merged.map((item) => item.name), ['新名称', '新增物品']);
  });

  test('full backup decodes item and instruction resources', () {
    final item = LifeItem(
      id: 'medicine-archive',
      name: '备份药品',
      category: LifeCategory.food,
      imagePaths: ['images/medicine.png'],
      detailImagePaths: {
        'instructions': ['images/instructions.png'],
      },
      details: {'kind': 'medicine'},
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
    final backupBytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': 'lifetool-item-backup',
          'version': 2,
          'items': [item.toJson()],
        }),
      ),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', backupBytes.length, backupBytes))
      ..addFile(ArchiveFile('images/medicine.png', 3, [1, 2, 3]))
      ..addFile(ArchiveFile('images/instructions.png', 2, [4, 5]));

    final decoded = ItemTransferService.decodeArchive(
      Uint8List.fromList(ZipEncoder().encode(archive)),
    );

    expect(decoded.items.single.imagePaths, ['images/medicine.png']);
    expect(decoded.items.single.detailImagePaths['instructions'], [
      'images/instructions.png',
    ]);
    expect(decoded.resources['images/medicine.png'], [1, 2, 3]);
    expect(decoded.resources['images/instructions.png'], [4, 5]);
  });

  test('item insights derive reminders and value from local records', () {
    final item = LifeItem(
      id: 'expiring',
      name: '保修中的设备',
      category: LifeCategory.housing,
      location: '客厅',
      purchasePrice: 1200,
      favorite: true,
      warrantyDate: DateTime.utc(2026, 9, 25),
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    final reminders = ItemInsights.reminders(
      [item],
      now: DateTime.utc(2026, 9, 22),
    );

    expect(reminders.single.kind, ReminderKind.warranty);
    expect(reminders.single.item.id, 'expiring');
    expect(ItemInsights.totalValue([item]), 1200);
    expect(ItemInsights.locationCounts([item]), {'客厅': 1});
  });

  test('backup rejects invalid image data before import', () {
    expect(
      () => ItemTransferService.decode(
        Uint8List.fromList(
          '{"format":"lifetool-item-backup","version":1,"items":[{"id":"bad","name":"损坏图片","category":"food","imageBase64":"not-base64"}]}'
              .codeUnits,
        ),
      ),
      throwsFormatException,
    );
  });

  testWidgets('dashboard shows life categories and opens item list from summary', (
    tester,
  ) async {
    await tester.pumpWidget(LifeToolApp(repository: _MemoryItemRepository()));
    await tester.pumpAndSettle();

    expect(find.text('生活总览'), findsOneWidget);
    expect(find.text('衣'), findsWidgets);
    expect(find.text('食品/药品'), findsWidgets);
    expect(find.text('住'), findsWidgets);
    expect(find.text('行'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('快捷操作'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.text('物品').first);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('名称'), findsOneWidget);
  });

  testWidgets(
    'storage errors leave the app usable instead of loading forever',
    (tester) async {
      await tester.pumpWidget(
        LifeToolApp(repository: _FailingItemRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('当前设备暂不支持持久化，数据仅在本次运行期间保留。'), findsOneWidget);

      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(find.text('数据与备份'), findsOneWidget);
      await tester.tap(find.text('媒体与存储'));
      await tester.pumpAndSettle();
      expect(find.text('应用数据目录'), findsOneWidget);
    },
  );
}
