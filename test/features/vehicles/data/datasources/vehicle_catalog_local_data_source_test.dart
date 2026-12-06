import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/vehicles/data/datasources/vehicle_catalog_local_data_source.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

void main() {
  final catalog = const VehicleCatalogLocalDataSourceImpl().getCatalog();

  void expectUnique(List<String> values, String reason) {
    expect(values, isNotEmpty, reason: reason);
    expect(values.toSet(), hasLength(values.length), reason: '$reason dups');
    for (final value in values) {
      expect(value.trim(), value, reason: '$reason "$value" untrimmed');
      expect(value, isNotEmpty, reason: reason);
    }
  }

  for (final type in VehicleType.values) {
    group(type.name, () {
      test('has makes and models, without duplicates', () {
        final makes = catalog[type.name];
        expect(makes, isNotNull);
        expectUnique(makes!.keys.toList(), '${type.name} makes');
        makes.forEach((make, models) {
          expectUnique(models, '$make models');
        });
      });
    });
  }

  test('covers popular Pakistani vehicles', () {
    expect(catalog['car']!.keys.take(3), ['Suzuki', 'Honda', 'Toyota']);
    expect(catalog['bike']!.keys.first, 'Honda');
    expect(catalog['car']!['Suzuki']!.first, 'Mehran');
    expect(catalog['car']!['Toyota'], contains('Corolla'));
    expect(catalog['car']!['Suzuki'], contains('Alto'));
    expect(catalog['bike']!['Honda'], contains('CD 70'));
    expect(catalog['bike']!['Yamaha'], contains('YBR 125'));
  });
}
