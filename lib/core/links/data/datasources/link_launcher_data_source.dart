import 'package:flutter/services.dart';

import '../../../error/exceptions.dart';

/// Hands a URI to the system. Errors are [NotFoundException]s.
abstract interface class LinkLauncherDataSource {
  Future<void> launch(Uri uri);
}

final class LinkLauncherDataSourceImpl implements LinkLauncherDataSource {
  const LinkLauncherDataSourceImpl(this._launch);

  /// Returns `false` when no app can open the URI.
  final Future<bool> Function(Uri uri) _launch;

  @override
  Future<void> launch(Uri uri) async {
    try {
      if (await _launch(uri)) return;
    } on PlatformException catch (e) {
      throw NotFoundException(e.toString());
    }
    throw NotFoundException('Nothing can open ${uri.scheme} links');
  }
}
