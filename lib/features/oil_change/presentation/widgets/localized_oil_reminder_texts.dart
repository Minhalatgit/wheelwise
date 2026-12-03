import 'dart:ui';

import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/oil_reminder_texts.dart';

/// Reminder texts in the device's language, usable without a `BuildContext`.
final class LocalizedOilReminderTexts implements OilReminderTexts {
  const LocalizedOilReminderTexts(this._locale);

  final Locale Function() _locale;

  AppLocalizations get _l10n {
    final locale = _locale();
    return lookupAppLocalizations(
      AppLocalizations.delegate.isSupported(locale)
          ? Locale(locale.languageCode)
          : AppLocalizations.supportedLocales.first,
    );
  }

  @override
  String get channelName => _l10n.oilChangeChannelName;

  @override
  String title(String vehicleName) =>
      _l10n.oilChangeNotificationTitle(vehicleName);

  @override
  String distanceBody(int kmLeft) => kmLeft > 0
      ? _l10n.oilChangeNotificationKmLeft(kmLeft)
      : _l10n.oilChangeNotificationOverdue;

  @override
  String timeBody(int months) => _l10n.oilChangeNotificationTime(months);
}
