// In plain words: reads and updates the user name shown on the profile.
import '../core/supabase_config.dart';
import '../models/user_profile.dart';

// Reads and updates the signed-in user's row in the `profiles` table.
class ProfileService {
  const ProfileService();

  // Returns null when nobody is signed in; callers then show "Farmer".
  Future<UserProfile?> getCurrentProfile() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;
    // Offline, or any read failure: fall back to what Supabase Auth cached
    // on this device, so the profile page still fills in with no signal.
    Map<String, dynamic>? row;
    try {
      row = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
    } catch (_) {
      row = null;
    }
    final authUser = supabase.auth.currentUser;
    final fallbackName =
        authUser?.userMetadata?['full_name'] as String? ?? '';
    final fallbackEmail = authUser?.email ?? '';

    // No profiles row yet, usually a sign-up where the insert trigger did
    // not run, so fall back to the name and email held by Supabase Auth.
    if (row == null) {
      return UserProfile(
        id: userId,
        fullName: fallbackName,
        email: fallbackEmail,
      );
    }

    return UserProfile(
      id: row['id'] as String? ?? userId,
      fullName: (row['full_name'] as String?)?.trim().isNotEmpty == true
          ? row['full_name'] as String
          : fallbackName,
      email: (row['email'] as String?)?.trim().isNotEmpty == true
          ? row['email'] as String
          : fallbackEmail,
    );
  }

  // Throws if row-level security rejects the update, which the edit
  // profile screen reports as "Could not save changes".
  Future<void> updateFullName(String fullName) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    await supabase
        .from('profiles')
        .update({'full_name': fullName})
        .eq('id', userId);
  }
}
