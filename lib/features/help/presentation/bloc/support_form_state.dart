part of 'support_form_bloc.dart';

/// Every state carries the screenshot picked so far, if any.
sealed class SupportFormState extends Equatable {
  const SupportFormState({this.attachment});

  final PickedImage? attachment;

  @override
  List<Object?> get props => [attachment];
}

final class SupportFormReady extends SupportFormState {
  const SupportFormReady({super.attachment});
}

/// Picking a screenshot failed (e.g. photo access denied).
final class SupportFormAttachmentFailure extends SupportFormState {
  const SupportFormAttachmentFailure({super.attachment, required this.failure});

  final Failure failure;

  @override
  List<Object?> get props => [attachment, failure];
}

final class SupportFormSubmitInProgress extends SupportFormState {
  const SupportFormSubmitInProgress({super.attachment});
}

final class SupportFormSubmitSuccess extends SupportFormState {
  const SupportFormSubmitSuccess({super.attachment});
}

final class SupportFormSubmitFailure extends SupportFormState {
  const SupportFormSubmitFailure({super.attachment, required this.failure});

  final Failure failure;

  @override
  List<Object?> get props => [attachment, failure];
}
