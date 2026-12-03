/// How a Google / Apple sign-in ended, when nothing went wrong.
enum SocialSignInResult {
  signedIn,

  /// The user closed the provider's sheet.
  cancelled,

  /// The provider is not set up or not supported on this build or device.
  unavailable,
}
