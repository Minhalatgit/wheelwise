import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/links/data/datasources/link_launcher_data_source.dart';

void main() {
  final uri = Uri.parse('https://example.com/terms');

  test('hands the URI to the system', () async {
    Uri? opened;
    await LinkLauncherDataSourceImpl((value) async {
      opened = value;
      return true;
    }).launch(uri);

    expect(opened, uri);
  });

  test('throws when nothing can open it', () {
    expect(
      LinkLauncherDataSourceImpl((_) async => false).launch(uri),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('throws our exception for a platform error', () {
    expect(
      LinkLauncherDataSourceImpl(
        (_) async => throw PlatformException(code: 'failed'),
      ).launch(uri),
      throwsA(isA<NotFoundException>()),
    );
  });
}
