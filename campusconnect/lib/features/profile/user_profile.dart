class UserProfile {
  final String uid;
  final String? email;
  final String? displayName;
  final String? program;
  final String? year;

  UserProfile({
    required this.uid,
    this.email,
    this.displayName,
    this.program,
    this.year,
  });

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
      program: data['program'] as String?,
      year: data['year'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'program': program,
      'year': year,
    };
  }
}