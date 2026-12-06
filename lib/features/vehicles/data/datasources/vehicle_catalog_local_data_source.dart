/// The built-in list of makes and models offered on the vehicle form.
abstract interface class VehicleCatalogLocalDataSource {
  /// Models per make, per vehicle type (keyed `car` / `bike`). Makes and
  /// models are ordered by how common they are in Pakistan, not alphabetically.
  Map<String, Map<String, List<String>>> getCatalog();
}

/// Pakistani-market catalog kept as a Dart constant. Not exhaustive: the
/// form offers "Other" for anything missing. Lists are ordered most popular
/// first (Map literals keep insertion order), so keep that when editing.
final class VehicleCatalogLocalDataSourceImpl
    implements VehicleCatalogLocalDataSource {
  const VehicleCatalogLocalDataSourceImpl();

  @override
  Map<String, Map<String, List<String>>> getCatalog() => _catalog;

  static const _genericBike = ['70cc', '100cc', '125cc', '150cc'];

  static const Map<String, Map<String, List<String>>> _catalog = {
    'car': {
      'Suzuki': [
        'Mehran',
        'Alto',
        'Cultus',
        'Wagon R',
        'Swift',
        'Bolan',
        'Ravi',
        'Every',
        'Liana',
        'Baleno',
        'Margalla',
        'Khyber',
        'APV',
        'Jimny',
        'Vitara',
        'Potohar',
      ],
      'Honda': [
        'Civic',
        'City',
        'BR-V',
        'Vezel',
        'HR-V',
        'Accord',
        'Fit',
        'Freed',
        'Grace',
        'Insight',
        'CR-V',
        'Jazz',
        'N-One',
        'N-Box',
        'Life',
        'Stream',
      ],
      'Toyota': [
        'Corolla',
        'Yaris',
        'Hilux',
        'Vitz',
        'Fortuner',
        'Prado',
        'Land Cruiser',
        'Aqua',
        'Prius',
        'Passo',
        'Revo',
        'Hiace',
        'Camry',
        'Rush',
        'Premio',
        'Allion',
        'Belta',
        'Vigo',
        'Surf',
        'Harrier',
        'Mark X',
        'Corolla Cross',
      ],
      'Kia': ['Sportage', 'Picanto', 'Stonic', 'Sorento', 'Carnival', 'Lucky'],
      'Hyundai': ['Tucson', 'Elantra', 'Sonata', 'Santa Fe', 'Porter'],
      'Changan': ['Alsvin', 'Oshan X7', 'Karvaan', 'Pickup'],
      'Daihatsu': [
        'Mira',
        'Cuore',
        'Move',
        'Tanto',
        'Hijet',
        'Charade',
        'Terios',
        'Copen',
      ],
      'Nissan': ['Dayz', 'Note', 'Sunny', 'Juke', 'Clipper', 'Roox', 'March'],
      'Mitsubishi': ['Lancer', 'Pajero', 'Mirage', 'Minica', 'Ek Wagon'],
      'MG': ['HS', 'ZS', 'ZS EV'],
      'Haval': ['Jolion', 'H6'],
      'United': ['Bravo', 'Alpha'],
      'Prince': ['Pearl', 'K07'],
      'DFSK': ['Glory', 'Glory 580'],
      'Proton': ['Saga', 'X70'],
      'FAW': ['V2', 'Carrier', 'X-PV'],
      'Chevrolet': ['Joy', 'Exclusive', 'Optra', 'Aveo'],
      'Mazda': ['Demio', 'Axela', 'CX-5'],
      'BAIC': ['BJ40', 'D20', 'X25'],
      'Mercedes-Benz': ['C-Class', 'E-Class', 'S-Class', 'GLE'],
      'BMW': ['3 Series', '5 Series', '7 Series', 'X1', 'X3', 'X5'],
      'Audi': ['A3', 'A4', 'A6', 'Q3', 'Q5', 'Q7'],
    },
    'bike': {
      'Honda': [
        'CD 70',
        'CG 125',
        'Pridor',
        'CB 150F',
        'CB 125F',
        'Deluxe',
        'Livo',
        'CD 70 Dream',
        'CG 125 Self Start',
        'CBR 150R',
        'CB 500F',
        'CBR 500R',
      ],
      'Yamaha': ['YBR 125', 'YBR 125G', 'YB125Z', 'YB125Z-DX', 'YZF-R15'],
      'Suzuki': [
        'GS 150',
        'GR 150',
        'GD 110',
        'GD 110S',
        'Gixxer 150',
        'GSX 125',
        'Burgman',
      ],
      'United': ['US 70', 'US 100', 'US 125 Deluxe', 'US 150'],
      'Road Prince': ['RP 70', 'RP 100', 'RP 125', 'Wego'],
      'Super Power': ['SP 70', 'SP 100', 'SP 125'],
      'Super Star': ['SS 70', 'SS 100', 'SS 125'],
      'Unique': ['UD 70', 'UD 100', 'UD 125'],
      'Hi Speed': ['SR 70', 'SR 100', 'SR 125', 'Infinity'],
      'Metro': ['MR 70', 'MR 100', 'MR 125'],
      'Ravi': _genericBike,
      'Eagle': _genericBike,
      'Crown': _genericBike,
      'Vlf': _genericBike,
      'Kawasaki': ['Ninja 400', 'Ninja 650', 'Z650'],
      'Benelli': ['TNT 15', '302S', 'Leoncino 500'],
    },
  };
}
