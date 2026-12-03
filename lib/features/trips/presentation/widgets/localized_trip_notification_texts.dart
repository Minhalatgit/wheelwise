import 'dart:ui';

import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/trip_notification_texts.dart';
import 'trip_labels.dart';

/// Notification text in the device's language, with English as fallback. It
/// needs no `BuildContext`, so the background service can use it.
final class LocalizedTripNotificationTexts implements TripNotificationTexts {
  const LocalizedTripNotificationTexts(this._locale);

  final Locale Function() _locale;

  AppLocalizations get _l10n {
    final locale = _locale();
    final supported = AppLocalizations.delegate.isSupported(locale)
        ? locale
        : const Locale('en');
    return lookupAppLocalizations(supported);
  }

  @override
  String get channelName => _l10n.tripChannelName;

  @override
  String get title => _l10n.tripNotificationRecording;

  @override
  String progress({
    required double distanceM,
    required Duration duration,
    required String vehicleName,
  }) {
    final l10n = _l10n;
    return l10n.tripNotificationProgress(
      l10n.tripDistanceKm(distanceM / 1000),
      tripDurationLabel(duration, l10n),
      vehicleName,
    );
  }
}
