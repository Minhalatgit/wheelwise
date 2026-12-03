import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';

/// Remembers that this install has shown the notification permission prompt.
/// Errors are [CacheException]s.
abstract interface class PushPromptLocalDataSource {
  Future<bool> wasAsked();

  Future<void> markAsked();
}

final class PushPromptLocalDataSourceImpl implements PushPromptLocalDataSource {
  const PushPromptLocalDataSourceImpl(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _askedKey = 'push_permission_asked';

  @override
  Future<bool> wasAsked() async {
    try {
      return await _preferences.getBool(_askedKey) ?? false;
    } on Exception catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<void> markAsked() async {
    try {
      await _preferences.setBool(_askedKey, true);
    } on Exception catch (e) {
      throw CacheException(e.toString());
    }
  }
}
