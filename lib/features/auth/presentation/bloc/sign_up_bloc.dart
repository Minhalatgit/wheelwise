import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/sign_up.dart';

part 'sign_up_event.dart';
part 'sign_up_state.dart';

/// Create account screen.
class SignUpBloc extends Bloc<SignUpEvent, SignUpState> {
  SignUpBloc({required this._signUp}) : super(const SignUpInitial()) {
    on<SignUpSubmitted>(_onSubmitted, transformer: droppable());
  }

  final SignUp _signUp;

  Future<void> _onSubmitted(
    SignUpSubmitted event,
    Emitter<SignUpState> emit,
  ) async {
    emit(const SignUpSubmitInProgress());
    final result = await _signUp(
      SignUpParams(
        fullName: event.fullName,
        email: event.email,
        phone: event.phone,
        password: event.password,
        acceptedTerms: event.acceptedTerms,
      ),
    );
    switch (result) {
      case Success():
        emit(SignUpSubmitSuccess(event.email.trim()));
      case Err(:final failure):
        emit(SignUpSubmitFailure(failure));
    }
  }
}
