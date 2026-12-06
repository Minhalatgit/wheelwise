import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/vehicles/data/datasources/vehicle_catalog_local_data_source.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

void main() {
  final catalog = const VehicleCatalogLocalDataSourceImpl().getCatalog();

  int compare(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

  void expectSortedAndUnique(List<String> values, String reason) {
    expect(values, isNotEmpty, reason: reason);
    expect(values.toSet(), hasLength(values.length), reason: '$reason dups');
    expect([...values]..sort(compare), values, reason: '$reason order');
    for (final value in values) {
      expect(value.trim(), value, reason: '$reason "$value" untrimmed');
      expect(value, isNotEmpty, reason: reason);
    }
  }

  for (final type in VehicleType.values) {
    group(type.name, () {
      test('has makes and models, sorted, without duplicates', () {
        final makes = catalog[type.name];
        expect(makes, isNotNull);
        expectSortedAndUnique(makes!.keys.toList(), '${type.name} makes');
        makes.forEach((make, models) {
          expectSortedAndUnique(models, '$make models');
        });
      });
    });
  }

  test('covers popular Pakistani vehicles', () {
    expect(catalog['car']!['Toyota'], contains('Corolla'));
    expect(catalog['car']!['Suzuki'], contains('Alto'));
    expect(catalog['bike']!['Honda'], contains('CD 70'));
    expect(catalog['bike']!['Yamaha'], contains('YBR 125'));
  });
}
