import 'package:equatable/equatable.dart';

import '../error/failures.dart';

/// The outcome of an operation that can fail: either [Success] or [Err].
///
/// Repositories and use cases return a [Result] instead of throwing.
/// Consumers handle both cases with an exhaustive `switch`.
sealed class Result<T> extends Equatable {
  const Result();
}

/// A successful [Result] carrying [data].
final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

/// A failed [Result] carrying a [Failure].
final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
