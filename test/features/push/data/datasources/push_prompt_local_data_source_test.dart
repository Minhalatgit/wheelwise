import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/push/data/datasources/push_prompt_local_data_source.dart';

class _MockPreferences extends Mock implements SharedPreferencesAsync {}

void main() {
  late _MockPreferences preferences;
  late PushPromptLocalDataSourceImpl source;

  setUp(() {
    preferences = _MockPreferences();
    source = PushPromptLocalDataSourceImpl(preferences);
  });

  test('has not asked until marked', () async {
    when(() => preferences.getBool('push_permission_asked'))
        .thenAnswer((_) async => null);
    expect(await source.wasAsked(), isFalse);

    when(() => preferences.getBool('push_permission_asked'))
        .thenAnswer((_) async => true);
    expect(await source.wasAsked(), isTrue);
  });

  test('stores the mark', () async {
    when(() => preferences.setBool('push_permission_asked', true))
        .thenAnswer((_) async {});
    await source.markAsked();
    verify(() => preferences.setBool('push_permission_asked', true)).called(1);
  });

  test('turns storage errors into CacheException', () async {
    when(() => preferences.getBool(any())).thenThrow(Exception());
    when(() => preferences.setBool(any(), any())).thenThrow(Exception());

    await expectLater(source.wasAsked(), throwsA(isA<CacheException>()));
    await expectLater(source.markAsked(), throwsA(isA<CacheException>()));
  });
}
