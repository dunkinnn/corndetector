// The signed-in user's profile, one row in the `profiles` table.
// In plain words: the name and email of the signed in user.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
  });

  final String id;
  final String fullName;
  final String email;

  // Throws if the row has no id, which means the profiles row is missing
  // for this user; name and email fall back to empty strings.
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      fullName: map['full_name'] as String? ?? '',
      email: map['email'] as String? ?? '',
    );
  }
}
