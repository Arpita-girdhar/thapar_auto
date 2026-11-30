import 'package:google_sign_in/google_sign_in.dart';

/// A single shared GoogleSignIn instance for the whole app.
///
/// Using one shared instance (instead of creating a new GoogleSignIn(...) on
/// every sign-in attempt) means calling signOut() here actually clears the
/// cached/auto-selected account, so the next sign-in shows the account
/// picker again instead of silently reusing whoever signed in last.
class GoogleAuthService {
  GoogleAuthService._();
  static final GoogleAuthService instance = GoogleAuthService._();

  final GoogleSignIn googleSignIn = GoogleSignIn(
    clientId:
        '816885099598-3r8gngraicf0s2b4ema91grjvlf25b23.apps.googleusercontent.com',
    hostedDomain: 'thapar.edu',
  );

  /// Clears the cached Google account so the next sign-in shows the account
  /// picker again (rather than silently reusing the last account).
  Future<void> signOut() async {
    try {
      await googleSignIn.signOut();
    } catch (_) {
      // Ignore — if there was no active session, signOut() can throw on
      // some platforms; logout should still proceed either way.
    }
  }
}
