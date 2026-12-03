import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:wheelwise/features/auth/data/datasources/social_credential_data_source.dart';
import 'package:wheelwise/features/auth/data/datasources/url_scheme_data_source.dart';
import 'package:wheelwise/features/auth/domain/repositories/auth_repository.dart';
import 'package:wheelwise/features/auth/domain/usecases/resend_sign_up_code.dart';
import 'package:wheelwise/features/auth/domain/usecases/reset_password.dart';
import 'package:wheelwise/features/auth/domain/usecases/send_password_reset_code.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in_with_provider.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_out.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_up.dart';
import 'package:wheelwise/features/auth/domain/usecases/verify_email.dart';
import 'package:wheelwise/features/auth/domain/usecases/verify_password_reset_code.dart';
import 'package:wheelwise/features/auth/domain/usecases/watch_auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_up_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/verify_email_bloc.dart';

// Data
class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockSocialCredentialDataSource extends Mock
    implements SocialCredentialDataSource {}

class MockUrlSchemeDataSource extends Mock implements UrlSchemeDataSource {}

class MockAuthRepository extends Mock implements AuthRepository {}

// Use cases
class MockWatchAuthUser extends Mock implements WatchAuthUser {}

class MockSignIn extends Mock implements SignIn {}

class MockSignInWithProvider extends Mock implements SignInWithProvider {}

class MockSignUp extends Mock implements SignUp {}

class MockVerifyEmail extends Mock implements VerifyEmail {}

class MockResendSignUpCode extends Mock implements ResendSignUpCode {}

class MockSendPasswordResetCode extends Mock implements SendPasswordResetCode {}

class MockVerifyPasswordResetCode extends Mock
    implements VerifyPasswordResetCode {}

class MockResetPassword extends Mock implements ResetPassword {}

class MockSignOut extends Mock implements SignOut {}

// Blocs
class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockSignInBloc extends MockBloc<SignInEvent, SignInState>
    implements SignInBloc {}

class MockSignUpBloc extends MockBloc<SignUpEvent, SignUpState>
    implements SignUpBloc {}

class MockVerifyEmailBloc extends MockBloc<VerifyEmailEvent, VerifyEmailState>
    implements VerifyEmailBloc {}

class MockForgotPasswordBloc
    extends MockBloc<ForgotPasswordEvent, ForgotPasswordState>
    implements ForgotPasswordBloc {}
