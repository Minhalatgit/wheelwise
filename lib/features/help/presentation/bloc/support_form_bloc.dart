import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/image_source_type.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/media/domain/usecases/pick_image.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/support_topic.dart';
import '../../domain/usecases/submit_support_ticket.dart';

part 'support_form_event.dart';
part 'support_form_state.dart';

/// The Contact support form. Topic and message live in the page's
/// controllers; the Bloc holds the picked screenshot and the submit status.
class SupportFormBloc extends Bloc<SupportFormEvent, SupportFormState> {
  SupportFormBloc({
    required this._pickImage,
    required this._submitSupportTicket,
  }) : super(const SupportFormReady()) {
    on<SupportFormAttachmentPicked>(
      _onAttachmentPicked,
      transformer: droppable(),
    );
    on<SupportFormAttachmentRemoved>(_onAttachmentRemoved);
    on<SupportFormSubmitted>(_onSubmitted, transformer: droppable());
  }

  final PickImage _pickImage;
  final SubmitSupportTicket _submitSupportTicket;

  Future<void> _onAttachmentPicked(
    SupportFormAttachmentPicked event,
    Emitter<SupportFormState> emit,
  ) async {
    final result = await _pickImage(PickImageParams(event.source));
    switch (result) {
      case Success(:final data?):
        emit(SupportFormReady(attachment: data));
      case Success():
        // Cancelled: keep the current screenshot.
        break;
      case Err(:final failure):
        emit(
          SupportFormAttachmentFailure(
            attachment: state.attachment,
            failure: failure,
          ),
        );
    }
  }

  void _onAttachmentRemoved(
    SupportFormAttachmentRemoved event,
    Emitter<SupportFormState> emit,
  ) => emit(const SupportFormReady());

  Future<void> _onSubmitted(
    SupportFormSubmitted event,
    Emitter<SupportFormState> emit,
  ) async {
    if (state is SupportFormSubmitSuccess) return;
    final attachment = state.attachment;
    emit(SupportFormSubmitInProgress(attachment: attachment));

    final result = await _submitSupportTicket(
      SubmitSupportTicketParams(
        topic: event.topic,
        message: event.message,
        attachment: attachment,
      ),
    );
    switch (result) {
      case Success():
        emit(SupportFormSubmitSuccess(attachment: attachment));
      case Err(:final failure):
        emit(
          SupportFormSubmitFailure(attachment: attachment, failure: failure),
        );
    }
  }
}
