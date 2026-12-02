// In plain words: signing up, signing in, signing out and changing a
// password.
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/setup_state.dart';
import '../core/supabase_config.dart';

// Thin wrapper around Supabase Auth for sign up, sign in, sign out, and
// password reset.
class AuthService {
  const AuthService();

  bool get isSignedIn => supabase.auth.currentSession != null;

  // Throws AuthException on wrong credentials or an unconfirmed email; the
  // login screen catches it and shows e.message in its error banner.
  Future<void> signIn({required String email, required String password}) {
    return supabase.auth.signInWithPassword(email: email, password: password);
  }

  // Returns true if the session is active immediately (email confirmation
  // disabled on the project), false if a confirmation email was sent instead.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
    return response.session != null;
  }

  // Supabase does not say whether the email exists, so the forgot-password
  // screen shows the same confirmation either way.
  Future<void> sendPasswordResetEmail(String email) {
    return supabase.auth.resetPasswordForEmail(email);
  }

  // Clears the local setup flag too, so the splash screen stops letting
  // this phone straight into the app.
  Future<void> signOut() async {
    await SetupState.clear();
    await supabase.auth.signOut();
  }

  // Re-verifies the current password before applying the new one, so a
  // hijacked but still-signed-in session can't silently change it.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    // No session means the caller reached this screen without signing in.
    final email = supabase.auth.currentUser?.email;
    if (email == null) throw StateError('No signed-in user.');
    // Throws AuthException when the current password is wrong, which the
    // change-password screen shows under that field.
    await supabase.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    await supabase.auth.updateUser(UserAttributes(password: newPassword));
  }
}
