import 'dart:developer';

import '../result/result.dart';
import 'exception_mapper.dart';
import 'exceptions.dart';
import 'failures.dart';

/// Runs [action] and wraps its value in [Success], or returns the matching
/// [Failure] in [Err].
///
/// Repository implementations wrap every data-source call in this so they
/// never throw. Known [AppException]s map to their failure; any other
/// [Exception] is logged and becomes an [UnexpectedFailure]. Errors (bugs)
/// are not caught.
Future<Result<T>> guardResult<T>(Future<T> Function() action) async {
  try {
    return Success(await action());
  } on AppException catch (e) {
    return Err(e.toFailure());
  } on Exception catch (e, stackTrace) {
    log('Unexpected exception', error: e, stackTrace: stackTrace);
    return Err(UnexpectedFailure(e.toString()));
  }
}
