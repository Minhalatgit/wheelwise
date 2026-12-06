/// The built-in list of makes and models offered on the vehicle form.
abstract interface class VehicleCatalogLocalDataSource {
  /// Models per make, per vehicle type (keyed `car` / `bike`). Makes and
  /// models are alphabetical.
  Map<String, Map<String, List<String>>> getCatalog();
}

/// Pakistani-market catalog kept as a Dart constant. Not exhaustive: the
/// form offers "Other" for anything missing. Keep every list alphabetical
/// (case-insensitive); the unit test checks it.
final class VehicleCatalogLocalDataSourceImpl
    implements VehicleCatalogLocalDataSource {
  const VehicleCatalogLocalDataSourceImpl();

  @override
  Map<String, Map<String, List<String>>> getCatalog() => _catalog;

  static const _genericBike = ['100cc', '125cc', '150cc', '70cc'];

  static const Map<String, Map<String, List<String>>> _catalog = {
    'car': {
      'Audi': ['A3', 'A4', 'A6', 'Q3', 'Q5', 'Q7'],
      'BAIC': ['BJ40', 'D20', 'X25'],
      'BMW': ['3 Series', '5 Series', '7 Series', 'X1', 'X3', 'X5'],
      'Changan': ['Alsvin', 'Karvaan', 'Oshan X7'],
      'Daihatsu': ['Charade', 'Cuore', 'Hijet', 'Mira', 'Move', 'Tanto'],
      'DFSK': ['Glory'],
      'Haval': ['H6', 'Jolion'],
      'Honda': ['Accord', 'BR-V', 'City', 'Civic', 'Fit', 'HR-V', 'Vezel'],
      'Hyundai': ['Elantra', 'Porter', 'Sonata', 'Tucson'],
      'Kia': ['Carnival', 'Picanto', 'Sorento', 'Sportage', 'Stonic'],
      'Mercedes-Benz': ['C-Class', 'E-Class', 'GLE', 'S-Class'],
      'MG': ['HS', 'ZS'],
      'Mitsubishi': ['Lancer', 'Minica', 'Mirage', 'Pajero'],
      'Nissan': ['Clipper', 'Dayz', 'Juke', 'Note', 'Sunny'],
      'Prince': ['Pearl'],
      'Proton': ['Saga', 'X70'],
      'Suzuki': [
        'Alto',
        'Bolan',
        'Cultus',
        'Every',
        'Jimny',
        'Ravi',
        'Swift',
        'Wagon R',
      ],
      'Toyota': [
        'Aqua',
        'Corolla',
        'Fortuner',
        'Hiace',
        'Hilux',
        'Land Cruiser',
        'Passo',
        'Prado',
        'Prius',
        'Revo',
        'Vitz',
        'Yaris',
      ],
      'United': ['Alpha', 'Bravo'],
    },
    'bike': {
      'Benelli': ['302S', 'Leoncino 500', 'TNT 15'],
      'Crown': _genericBike,
      'Eagle': _genericBike,
      'Hi Speed': _genericBike,
      'Honda': [
        'CB 125F',
        'CB 150F',
        'CBR 150R',
        'CD 70',
        'CG 125',
        'Deluxe',
        'Livo',
        'Pridor',
      ],
      'Kawasaki': ['Ninja 400', 'Ninja 650', 'Z650'],
      'Metro': _genericBike,
      'Ravi': _genericBike,
      'Road Prince': _genericBike,
      'Super Power': _genericBike,
      'Suzuki': ['Burgman', 'GD 110', 'Gixxer', 'GR 150', 'GS 150'],
      'Unique': _genericBike,
      'United': ['US 100', 'US 125 Deluxe', 'US 150', 'US 70'],
      'Vlf': _genericBike,
      'Yamaha': ['YB125Z', 'YBR 125', 'YBR 125G', 'YZF-R15'],
    },
  };
}
