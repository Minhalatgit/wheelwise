import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/data/models/auth_user_model.dart';
import 'package:wheelwise/features/auth/data/models/social_credential_response.dart';
import 'package:wheelwise/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/domain/entities/sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';
import 'package:wheelwise/features/auth/domain/entities/social_sign_in_result.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  setUpAll(() => registerFallbackValue(SocialProvider.google));

  late MockAuthRemoteDataSource remote;
  late MockSocialCredentialDataSource social;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = MockAuthRemoteDataSource();
    social = MockSocialCredentialDataSource();
    repository = AuthRepositoryImpl(remote, social);
  });

  /// Every exception the data source can throw and the failure it becomes.
  final exceptionCases = <(AppException, Failure)>[
    (const AuthenticationException('bad'), const AuthenticationFailure('bad')),
    (const NetworkException('offline'), const NetworkFailure('offline')),
    (const ServerException('500'), const ServerFailure('500')),
  ];

  group('watchAuthUser', () {
    test('maps models to entities and null to null', () {
      when(() => remote.watchAuthUser()).thenAnswer(
        (_) => Stream.fromIterable([
          null,
          const AuthUserModel(id: 'u1', email: 'ali@example.com'),
        ]),
      );

      expect(
        repository.watchAuthUser(),
        emitsInOrder([
          null,
          const AuthUser(id: 'u1', email: 'ali@example.com'),
          emitsDone,
        ]),
      );
    });

    test('skips stream errors and keeps emitting', () {
      final controller = StreamController<AuthUserModel?>();
      when(() => remote.watchAuthUser()).thenAnswer((_) => controller.stream);

      expect(
        repository.watchAuthUser(),
        emitsInOrder([
          const AuthUser(id: 'u1', email: 'a@b.c'),
          null,
          emitsDone,
        ]),
      );

      controller
        ..add(const AuthUserModel(id: 'u1', email: 'a@b.c'))
        ..addError(Exception('refresh failed'))
        ..add(null)
        ..close();
    });
  });

  group('signInWithProvider', () {
    const credential = SocialCredential(
      idToken: 'token',
      rawNonce: 'nonce',
      fullName: 'Ali Khan',
    );

    void stubCredential(SocialCredentialResponse response) =>
        when(() => social.requestCredential(SocialProvider.apple))
            .thenAnswer((_) async => response);

    When<Future<bool>> whenExchange() => when(
      () => remote.signInWithIdToken(
        provider: SocialProvider.apple,
        idToken: 'token',
        rawNonce: 'nonce',
      ),
    );

    Future<Result<SocialSignInResult>> signIn() =>
        repository.signInWithProvider(SocialProvider.apple);

    setUp(() {
      when(() => remote.completeSocialProfile(fullName: 'Ali Khan'))
          .thenAnswer((_) async {});
    });

    test('exchanges the token, then completes the profile', () async {
      stubCredential(credential);
      whenExchange().thenAnswer((_) async => true);

      expect(await signIn(), const Success(SocialSignInResult.signedIn));
      verify(() => remote.completeSocialProfile(fullName: 'Ali Khan'));
    });

    test('stays signed in when completing the profile fails', () async {
      stubCredential(credential);
      whenExchange().thenAnswer((_) async => true);
      when(() => remote.completeSocialProfile(fullName: 'Ali Khan'))
          .thenThrow(const ServerException('500'));

      expect(await signIn(), const Success(SocialSignInResult.signedIn));
    });

    test('is unavailable when Supabase has the provider off', () async {
      stubCredential(credential);
      whenExchange().thenAnswer((_) async => false);

      expect(await signIn(), const Success(SocialSignInResult.unavailable));
      verifyNever(
        () => remote.completeSocialProfile(fullName: any(named: 'fullName')),
      );
    });

    for (final (response, result) in [
      (const SocialCredentialCancelled(), SocialSignInResult.cancelled),
      (const SocialCredentialUnavailable(), SocialSignInResult.unavailable),
    ]) {
      test('returns $result without calling Supabase', () async {
        stubCredential(response);

        expect(await signIn(), Success(result));
        verifyZeroInteractions(remote);
      });
    }

    for (final (exception, failure) in exceptionCases) {
      test('maps $exception from the provider sheet', () async {
        when(() => social.requestCredential(SocialProvider.apple))
            .thenThrow(exception);

        expect(await signIn(), Err<SocialSignInResult>(failure));
      });

      test('maps $exception from the token exchange', () async {
        stubCredential(credential);
        whenExchange().thenThrow(exception);

        expect(await signIn(), Err<SocialSignInResult>(failure));
      });
    }
  });

  group('signIn', () {
    void stub(bool confirmed) =>
        when(() => remote.signIn(email: 'a@b.c', password: 'pw'))
            .thenAnswer((_) async => confirmed);

    test('returns signedIn when the email is confirmed', () async {
      stub(true);
      expect(
        await repository.signIn(email: 'a@b.c', password: 'pw'),
        const Success(SignInResult.signedIn),
      );
    });

    test('returns emailNotConfirmed otherwise', () async {
      stub(false);
      expect(
        await repository.signIn(email: 'a@b.c', password: 'pw'),
        const Success(SignInResult.emailNotConfirmed),
      );
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.signIn(email: 'a@b.c', password: 'pw'))
            .thenThrow(exception);
        expect(
          await repository.signIn(email: 'a@b.c', password: 'pw'),
          Err<SignInResult>(failure),
        );
      });
    }
  });

  /// The void operations: each forwards to the data source and maps errors.
  final voidCases =
      <(String, Future<void> Function(), Future<Object> Function())>[
        (
          'signUp',
          () => remote.signUp(
            fullName: 'Ali',
            email: 'a@b.c',
            phone: null,
            password: 'pw',
            acceptedTerms: true,
          ),
          () => repository.signUp(
            fullName: 'Ali',
            email: 'a@b.c',
            phone: null,
            password: 'pw',
            acceptedTerms: true,
          ),
        ),
        (
          'verifyEmail',
          () => remote.verifyEmail(email: 'a@b.c', code: '123456'),
          () => repository.verifyEmail(email: 'a@b.c', code: '123456'),
        ),
        (
          'resendSignUpCode',
          () => remote.resendSignUpCode('a@b.c'),
          () => repository.resendSignUpCode('a@b.c'),
        ),
        (
          'sendPasswordResetCode',
          () => remote.sendPasswordResetCode('a@b.c'),
          () => repository.sendPasswordResetCode('a@b.c'),
        ),
        (
          'verifyPasswordResetCode',
          () => remote.verifyPasswordResetCode(email: 'a@b.c', code: '123456'),
          () => repository.verifyPasswordResetCode(
            email: 'a@b.c',
            code: '123456',
          ),
        ),
        (
          'updatePassword',
          () => remote.updatePassword('newpass12'),
          () => repository.updatePassword('newpass12'),
        ),
        ('signOut', () => remote.signOut(), () => repository.signOut()),
      ];

  for (final (name, remoteCall, repositoryCall) in voidCases) {
    group(name, () {
      test('returns Success when the data source succeeds', () async {
        when(remoteCall).thenAnswer((_) async {});

        expect(await repositoryCall(), const Success<void>(null));
        verify(remoteCall).called(1);
      });

      for (final (exception, failure) in exceptionCases) {
        test(
          'maps ${exception.runtimeType} to ${failure.runtimeType}',
          () async {
            when(remoteCall).thenThrow(exception);
            expect(await repositoryCall(), Err<void>(failure));
          },
        );
      }
    });
  }
}
