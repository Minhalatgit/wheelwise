import 'package:equatable/equatable.dart';

/// What a provider's native sign-in sheet returned.
sealed class SocialCredentialResponse extends Equatable {
  const SocialCredentialResponse();

  @override
  List<Object?> get props => [];
}

final class SocialCredential extends SocialCredentialResponse {
  const SocialCredential({
    required this.idToken,
    required this.rawNonce,
    this.fullName,
  });

  final String idToken;

  /// The unhashed nonce; [idToken] carries its SHA-256.
  final String rawNonce;

  /// Google: the account's display name. Apple: only the first time the user
  /// authorizes the app, as its ID token has no name.
  final String? fullName;

  /// Keeps the token out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [idToken, rawNonce, fullName];
}

final class SocialCredentialCancelled extends SocialCredentialResponse {
  const SocialCredentialCancelled();
}

final class SocialCredentialUnavailable extends SocialCredentialResponse {
  const SocialCredentialUnavailable();
}
