import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetool/l10n/vehicle_localizations.dart';
import 'package:lifetool/models/vehicle.dart';
import 'package:lifetool/screens/vehicle_detail_page.dart';
import 'package:lifetool/screens/vehicle_editor_page.dart';
import 'package:lifetool/screens/vehicle_list_page.dart';
import 'package:lifetool/screens/vehicle_record_editor_page.dart';
import 'package:lifetool/screens/vehicle_support.dart';

final _labels = VehicleLabels(const Locale('en', 'US'));

void main() {
  test('vehicleCopyWith updates parent fields and preserves child records', () {
    final fuel = VehicleFuelEntry(
      id: 'fuel-1',
      vehicleId: 'vehicle-1',
      date: DateTime(2026, 9, 1),
      amount: 240,
    );
    final original = Vehicle(
      id: 'vehicle-1',
      name: 'Family car',
      plate: 'A12345',
      fuelEntries: [fuel],
      insuranceDate: DateTime(2027, 1, 1),
    );

    final updated = vehicleCopyWith(
      original,
      name: 'Daily car',
      insuranceDate: null,
    );

    expect(updated.name, 'Daily car');
    expect(updated.insuranceDate, isNull);
    expect(updated.fuelEntries.single.id, 'fuel-1');
    expect(updated.createdAt, original.createdAt);
    expect(updated.updatedAt, isNotNull);
  });

  testWidgets('vehicle list exposes an empty state and opens the editor', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en', 'US'),
      home: VehicleListPage(vehicles: const [], labels: _labels),
    ));
    await tester.pumpAndSettle();

    expect(find.text(_labels.noVehicles), findsOneWidget);
    expect(find.text(_labels.addVehicle), findsWidgets);

    await tester.tap(find.text(_labels.addVehicle).first);
    await tester.pumpAndSettle();
    expect(find.text(_labels.editVehicle), findsNothing);
    expect(find.text(_labels.addVehicle), findsOneWidget);
    expect(find.text(_labels.name), findsOneWidget);
  });

  testWidgets('vehicle editor returns a typed vehicle through its route', (tester) async {
    Vehicle? result;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en', 'US'),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<Vehicle>(
                MaterialPageRoute(
                  builder: (_) => VehicleEditorPage(labels: _labels),
                ),
              );
            },
            child: const Text('launch'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('launch'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Daily driver');
    for (var index = 0; index < 6; index++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(_labels.save));
    await tester.pumpAndSettle();

    expect(result?.name, 'Daily driver');
  });

  testWidgets('fuel form returns a typed child record and shows photo action', (tester) async {
    Object? result;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en', 'US'),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<Object>(
                MaterialPageRoute(
                  builder: (_) => VehicleFuelEditorPage(
                    vehicleId: 'vehicle-1',
                    labels: _labels,
                  ),
                ),
              );
            },
            child: const Text('launch'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('launch'));
    await tester.pumpAndSettle();

    expect(find.text(_labels.addFuel), findsOneWidget);
    for (var index = 0; index < 6; index++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(find.text(_labels.addPhotos), findsOneWidget);
    await tester.tap(find.text(_labels.save));
    await tester.pumpAndSettle();

    expect(result, isA<VehicleFuelEntry>());
    expect((result! as VehicleFuelEntry).vehicleId, 'vehicle-1');
  });

  testWidgets('vehicle detail exposes direct maintenance and document actions', (tester) async {
    final vehicle = Vehicle(id: 'vehicle-1', name: 'Daily driver');
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en', 'US'),
      home: VehicleDetailPage(vehicle: vehicle, labels: _labels),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip(_labels.addFuel), findsOneWidget);
    await tester.tap(find.byTooltip(_labels.addFuel));
    await tester.pumpAndSettle();
    expect(find.text(_labels.addFuel), findsOneWidget);
  });
}
