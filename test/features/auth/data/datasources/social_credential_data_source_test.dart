import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/utils/sha256.dart';
import 'package:wheelwise/features/auth/data/datasources/social_credential_data_source.dart';
import 'package:wheelwise/features/auth/data/models/social_credential_response.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

class _MockGoogleAccount extends Mock implements GoogleSignInAccount {}

void main() {
  const webId = 'web.apps.googleusercontent.com';
  const iosId = '123-abc.apps.googleusercontent.com';
  const scheme = 'com.googleusercontent.apps.123-abc';

  late _MockGoogleSignIn google;
  late MockUrlSchemeDataSource urlSchemes;
  late int nonces;
  String? appleNonce;
  late Future<AuthorizationCredentialAppleID> Function() apple;

  setUp(() {
    google = _MockGoogleSignIn();
    urlSchemes = MockUrlSchemeDataSource();
    nonces = 0;
    appleNonce = null;
    when(
      () => google.initialize(
        clientId: any(named: 'clientId'),
        serverClientId: any(named: 'serverClientId'),
        nonce: any(named: 'nonce'),
      ),
    ).thenAnswer((_) async {});
    when(() => google.signOut()).thenAnswer((_) async {});
    when(() => urlSchemes.isRegistered(scheme)).thenAnswer((_) async => true);
  });

  SocialCredentialDataSourceImpl build({
    TargetPlatform platform = TargetPlatform.android,
    GoogleClientIds ids = const GoogleClientIds(web: webId, ios: iosId),
  }) => SocialCredentialDataSourceImpl(
    google: google,
    requestAppleCredential: ({required scopes, nonce}) {
      appleNonce = nonce;
      return apple();
    },
    urlSchemes: urlSchemes,
    clientIds: ids,
    platform: platform,
    generateNonce: () => 'nonce-${++nonces}',
  );

  void stubAccount(String? idToken, {String? displayName}) {
    final account = _MockGoogleAccount();
    when(() => account.displayName).thenReturn(displayName);
    when(() => account.authentication)
        .thenReturn(GoogleSignInAuthentication(idToken: idToken));
    when(() => google.authenticate()).thenAnswer((_) async => account);
  }

  void verifyNoGoogleCalls() => verifyZeroInteractions(google);

  group('Google', () {
    test('returns the token and the raw nonce behind the hashed one', () async {
      stubAccount('token');

      final response = await build().requestCredential(SocialProvider.google);

      expect(
        response,
        const SocialCredential(idToken: 'token', rawNonce: 'nonce-1'),
      );
      verify(
        () => google.initialize(
          serverClientId: webId,
          nonce: sha256Hex('nonce-1'),
        ),
      ).called(1);
      verify(() => google.signOut()).called(1);
    });

    test('returns the account display name as the full name', () async {
      stubAccount('token', displayName: ' Ali Khan ');

      final response = await build().requestCredential(SocialProvider.google);

      expect(
        response,
        const SocialCredential(
          idToken: 'token',
          rawNonce: 'nonce-1',
          fullName: 'Ali Khan',
        ),
      );
    });

    test('initializes once and reuses its nonce', () async {
      stubAccount('token');
      final dataSource = build();

      await dataSource.requestCredential(SocialProvider.google);
      final second = await dataSource.requestCredential(SocialProvider.google);

      expect((second as SocialCredential).rawNonce, 'nonce-1');
      verify(
        () => google.initialize(
          serverClientId: any(named: 'serverClientId'),
          nonce: any(named: 'nonce'),
        ),
      ).called(1);
    });

    test('passes the iOS client ID on iOS', () async {
      stubAccount('token');

      await build(platform: TargetPlatform.iOS)
          .requestCredential(SocialProvider.google);

      verify(
        () => google.initialize(
          clientId: iosId,
          serverClientId: webId,
          nonce: any(named: 'nonce'),
        ),
      ).called(1);
    });

    for (final (name, platform, ids) in [
      ('Android without a web ID', TargetPlatform.android, ''),
      ('iOS without an iOS ID', TargetPlatform.iOS, ''),
      ('iOS with a malformed ID', TargetPlatform.iOS, 'nonsense'),
    ]) {
      test('is unavailable on $name', () async {
        final response = await build(
          platform: platform,
          ids: GoogleClientIds(ios: ids),
        ).requestCredential(SocialProvider.google);

        expect(response, const SocialCredentialUnavailable());
        verifyNoGoogleCalls();
      });
    }

    test('is unavailable on iOS without the URL scheme', () async {
      when(() => urlSchemes.isRegistered(scheme))
          .thenAnswer((_) async => false);

      final response = await build(platform: TargetPlatform.iOS)
          .requestCredential(SocialProvider.google);

      expect(response, const SocialCredentialUnavailable());
      verifyNoGoogleCalls();
    });

    for (final (code, expected) in [
      (GoogleSignInExceptionCode.canceled, const SocialCredentialCancelled()),
      (
        GoogleSignInExceptionCode.clientConfigurationError,
        const SocialCredentialUnavailable(),
      ),
      (
        GoogleSignInExceptionCode.providerConfigurationError,
        const SocialCredentialUnavailable(),
      ),
      (
        GoogleSignInExceptionCode.uiUnavailable,
        const SocialCredentialUnavailable(),
      ),
    ]) {
      test('maps ${code.name} to $expected', () async {
        when(() => google.authenticate())
            .thenThrow(GoogleSignInException(code: code));

        expect(
          await build().requestCredential(SocialProvider.google),
          expected,
        );
      });
    }

    for (final (name, error) in <(String, Exception)>[
      (
        'an unknown SDK error',
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
        ),
      ),
      ('a platform error', PlatformException(code: 'boom')),
    ]) {
      test('throws on $name', () async {
        when(() => google.authenticate()).thenThrow(error);

        await expectLater(
          build().requestCredential(SocialProvider.google),
          throwsA(isA<AuthenticationException>()),
        );
      });
    }

    test('throws without an ID token', () async {
      stubAccount(null);

      await expectLater(
        build().requestCredential(SocialProvider.google),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });

  group('Apple', () {
    AuthorizationCredentialAppleID credential({
      String? token = 'token',
      String? givenName,
      String? familyName,
    }) => AuthorizationCredentialAppleID(
      userIdentifier: 'u',
      givenName: givenName,
      familyName: familyName,
      authorizationCode: 'code',
      email: null,
      identityToken: token,
      state: null,
    );

    Future<SocialCredentialResponse> request({
      TargetPlatform platform = TargetPlatform.iOS,
    }) => build(platform: platform).requestCredential(SocialProvider.apple);

    test('sends the hashed nonce and returns the raw one', () async {
      apple = () async => credential(givenName: 'Ali', familyName: 'Khan');

      expect(
        await request(),
        const SocialCredential(
          idToken: 'token',
          rawNonce: 'nonce-1',
          fullName: 'Ali Khan',
        ),
      );
      expect(appleNonce, sha256Hex('nonce-1'));
    });

    test('has no name after the first authorization', () async {
      apple = () async => credential();

      expect((await request() as SocialCredential).fullName, isNull);
    });

    test('is unavailable off iOS', () async {
      expect(
        await request(platform: TargetPlatform.android),
        const SocialCredentialUnavailable(),
      );
    });

    for (final (code, expected) in [
      (AuthorizationErrorCode.canceled, const SocialCredentialCancelled()),
      (AuthorizationErrorCode.unknown, const SocialCredentialUnavailable()),
      (AuthorizationErrorCode.notHandled, const SocialCredentialUnavailable()),
      (
        AuthorizationErrorCode.notInteractive,
        const SocialCredentialUnavailable(),
      ),
    ]) {
      test('maps ${code.name} to $expected', () async {
        apple = () async => throw SignInWithAppleAuthorizationException(
          code: code,
          message: 'm',
        );

        expect(await request(), expected);
      });
    }

    test('is unavailable when not supported', () async {
      apple = () async =>
          throw const SignInWithAppleNotSupportedException(message: 'm');

      expect(await request(), const SocialCredentialUnavailable());
    });

    test('throws when authorization fails', () async {
      apple = () async => throw const SignInWithAppleAuthorizationException(
        code: AuthorizationErrorCode.failed,
        message: 'm',
      );

      await expectLater(request(), throwsA(isA<AuthenticationException>()));
    });

    test('throws without an ID token', () async {
      apple = () async => credential(token: null);

      await expectLater(request(), throwsA(isA<AuthenticationException>()));
    });
  });
}
