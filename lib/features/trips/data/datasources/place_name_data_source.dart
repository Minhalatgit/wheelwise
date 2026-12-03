import 'package:geocoding/geocoding.dart';

import '../../../../core/error/exceptions.dart';
import '../models/place_model.dart';

/// The platform's reverse geocoder (needs a connection). Errors are
/// [NetworkException]s.
abstract interface class PlaceNameDataSource {
  /// The place at the coordinates, or `null` when the geocoder knows none.
  Future<PlaceModel?> getPlace(double latitude, double longitude);
}

final class PlaceNameDataSourceImpl implements PlaceNameDataSource {
  const PlaceNameDataSourceImpl(
    this._lookup, {
    this.timeout = const Duration(seconds: 5),
  });

  /// `Geocoding().placemarkFromCoordinates`.
  final Future<List<Placemark>> Function(double, double) _lookup;
  final Duration timeout;

  @override
  Future<PlaceModel?> getPlace(double latitude, double longitude) async {
    try {
      final places = await _lookup(latitude, longitude).timeout(timeout);
      final place = places.firstOrNull;
      return place == null
          ? null
          : PlaceModel(
              subLocality: place.subLocality,
              locality: place.locality,
              street: place.thoroughfare,
              name: place.name,
            );
    } on Exception catch (e) {
      throw NetworkException(e.toString());
    }
  }
}
