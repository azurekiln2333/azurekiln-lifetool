import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetool/models/life_workspace.dart';
import 'package:lifetool/screens/garden_page.dart';
import 'package:lifetool/screens/home_records_page.dart';

void main() {
  testWidgets('home editor returns a dedicated HomeRecord', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const SizedBox.shrink(),
      ),
    );

    final result = navigatorKey.currentState!.push<HomeRecord>(
      MaterialPageRoute(builder: (_) => const HomeEditorPage()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Apartment');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-editor-save')),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('home-editor-save')));
    await tester.pumpAndSettle();

    expect((await result)?.name, 'Apartment');
  });

  testWidgets('plant detail care action appends typed history', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final plant = PlantRecord(id: 'plant-1', name: 'Basil');
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const SizedBox.shrink(),
      ),
    );

    final result = navigatorKey.currentState!.push<PlantDetailResult>(
      MaterialPageRoute(builder: (_) => PlantDetailPage(plant: plant)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();

    expect(find.text('Water'), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plant-detail-save')));
    await tester.pumpAndSettle();
    expect((await result)?.plant?.careHistory.single.kind, 'water');
    expect((await result)?.plant?.lastWatered, isNotNull);
  });
}
