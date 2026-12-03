import 'package:equatable/equatable.dart';

/// The parts of a reverse-geocoded place the app uses. Never leaves the
/// device, so it has no JSON.
final class PlaceModel extends Equatable {
  const PlaceModel({this.subLocality, this.locality, this.street, this.name});

  final String? subLocality;
  final String? locality;
  final String? street;
  final String? name;

  /// The most local area name available.
  String? toEntity() {
    for (final value in [subLocality, locality, street, name]) {
      final text = value?.trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  @override
  List<Object?> get props => [subLocality, locality, street, name];
}
