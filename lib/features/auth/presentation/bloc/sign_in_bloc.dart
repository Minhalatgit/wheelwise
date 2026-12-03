import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/entities/social_sign_in_result.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_in_with_provider.dart';

part 'sign_in_event.dart';
part 'sign_in_state.dart';

/// Sign in screen. After a successful sign-in the router's redirect leaves
/// the screen.
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc({required this._signIn, required this._signInWithProvider})
    : super(const SignInInitial()) {
    on<SignInSubmitted>(_onSubmitted, transformer: droppable());
    on<SignInProviderRequested>(_onProviderRequested, transformer: droppable());
  }

  final SignIn _signIn;
  final SignInWithProvider _signInWithProvider;

  Future<void> _onSubmitted(
    SignInSubmitted event,
    Emitter<SignInState> emit,
  ) async {
    emit(const SignInSubmitInProgress());
    final result = await _signIn(
      SignInParams(email: event.email, password: event.password),
    );
    switch (result) {
      case Success(data: SignInResult.signedIn):
        emit(const SignInSubmitSuccess());
      case Success(data: SignInResult.emailNotConfirmed):
        emit(SignInEmailNotConfirmed(event.email.trim()));
      case Err(:final failure):
        emit(SignInSubmitFailure(failure));
    }
  }

  Future<void> _onProviderRequested(
    SignInProviderRequested event,
    Emitter<SignInState> emit,
  ) async {
    emit(SignInProviderInProgress(event.provider));
    final result = await _signInWithProvider(
      SignInWithProviderParams(event.provider),
    );
    switch (result) {
      case Success(data: SocialSignInResult.signedIn):
        emit(const SignInSubmitSuccess());
      case Success(data: SocialSignInResult.cancelled):
        emit(const SignInInitial());
      case Success(data: SocialSignInResult.unavailable):
        emit(SignInProviderUnavailable(event.provider));
      case Err(:final failure):
        emit(SignInProviderFailure(event.provider, failure));
    }
  }
}
