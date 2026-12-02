// In plain words: remembers that this phone has been set up, so the app
// still opens when there is no signal.
import 'package:shared_preferences/shared_preferences.dart';

// Supabase can only refresh a login while online, so a phone left offline
// for a long time can lose its session. The app is usable offline, so entry
// is gated on this flag rather than on a live session; syncing still needs
// a real session.
class SetupState {
  const SetupState._();

  static const _key = 'setup_done';

  // Set after a successful sign in or sign up.
  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  // Cleared on sign out, which sends the user back to the login screen.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static Future<bool> isDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }
}
