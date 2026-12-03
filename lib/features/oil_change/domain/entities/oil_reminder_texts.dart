/// The user-facing text of reminders. The domain only declares it; the
/// presentation layer provides the localized implementation.
abstract interface class OilReminderTexts {
  String get channelName;
  String title(String vehicleName);
  String distanceBody(int kmLeft);
  String timeBody(int months);
}
