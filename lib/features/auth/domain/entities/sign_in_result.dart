/// What happened when the user tried to sign in with a correct password.
enum SignInResult {
  /// The user now has a session.
  signedIn,

  /// The account exists but its email address was never verified, so no
  /// session was created. The user has to enter the emailed code first.
  emailNotConfirmed,
}
