part of 'support_form_bloc.dart';

sealed class SupportFormEvent extends Equatable {
  const SupportFormEvent();

  @override
  List<Object?> get props => [];
}

/// The user chose where to take a screenshot from.
final class SupportFormAttachmentPicked extends SupportFormEvent {
  const SupportFormAttachmentPicked(this.source);

  final ImageSourceType source;

  @override
  List<Object?> get props => [source];
}

/// The user removed the attached screenshot.
final class SupportFormAttachmentRemoved extends SupportFormEvent {
  const SupportFormAttachmentRemoved();
}

/// The user tapped Send with a valid form.
final class SupportFormSubmitted extends SupportFormEvent {
  const SupportFormSubmitted({required this.topic, required this.message});

  final SupportTopic topic;
  final String message;

  @override
  List<Object?> get props => [topic, message];
}
