import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/app/config/app_info.dart';

void main() {
  test('version matches pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((line) => line.startsWith('version:'));
    final version = line.substring('version:'.length).trim().split('+').first;

    expect(AppInfo.version, version);
  });
}
