/// The words of the "Recording trip" notification. The app supplies them in
/// the device's language.
abstract interface class TripNotificationTexts {
  String get channelName;

  String get title;

  String progress({
    required double distanceM,
    required Duration duration,
    required String vehicleName,
  });
}
