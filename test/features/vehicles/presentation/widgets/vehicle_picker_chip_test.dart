import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/presentation/widgets/vehicle_picker_chip.dart';

import '../../../../helpers/pump_app.dart';
import '../../vehicle_test_data.dart';

void main() {
  final themes = [('light', AppTheme.light), ('dark', AppTheme.dark)];

  Future<List<Vehicle>> pump(
    WidgetTester tester, {
    required List<Vehicle> vehicles,
    ThemeData? theme,
    bool enabled = true,
  }) async {
    final picked = <Vehicle>[];
    await tester.pumpApp(
      Scaffold(
        body: VehiclePickerChip(
          vehicle: corolla,
          vehicles: vehicles,
          onSelected: enabled ? picked.add : null,
        ),
      ),
      theme: theme,
    );
    return picked;
  }

  testWidgets('is a plain label with a single vehicle', (tester) async {
    await pump(tester, vehicles: [corolla]);

    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(find.byKey(const Key('vehiclePicker.chip')), findsNothing);
  });

  testWidgets('is a plain label without a callback', (tester) async {
    await pump(tester, vehicles: [corolla, honda], enabled: false);

    expect(find.byKey(const Key('vehiclePicker.chip')), findsNothing);
  });

  for (final (name, theme) in themes) {
    testWidgets('lists the vehicles and reports the pick ($name)', (
      tester,
    ) async {
      final picked = await pump(
        tester,
        vehicles: [corolla, honda],
        theme: theme,
      );

      await tester.tap(find.byKey(const Key('vehiclePicker.chip')));
      await tester.pumpAndSettle();

      expect(find.text('Choose a vehicle'), findsOneWidget);
      expect(find.text('Honda CG 125'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('vehiclePicker.v2')));
      await tester.pumpAndSettle();

      expect(picked, [honda]);
    });
  }

  testWidgets('picking the current vehicle reports nothing', (tester) async {
    final picked = await pump(tester, vehicles: [corolla, honda]);

    await tester.tap(find.byKey(const Key('vehiclePicker.chip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vehiclePicker.v1')));
    await tester.pumpAndSettle();

    expect(picked, isEmpty);
  });
}
