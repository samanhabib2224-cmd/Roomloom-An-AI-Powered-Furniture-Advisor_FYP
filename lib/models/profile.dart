class Profile {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? profileImage;
  final bool isBlocked; // new
  final bool suspicious; // new
  final int reportsCount; // optional

  Profile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.profileImage,
    this.isBlocked = false,
    this.suspicious = false,
    this.reportsCount = 0,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'],
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'customer',
      profileImage: map['profile_image'],
      isBlocked: map['is_blocked'] ?? false,
      suspicious: map['suspicious'] ?? false,
      reportsCount: map['reports_count'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'profile_image': profileImage,
      'is_blocked': isBlocked,
      'suspicious': suspicious,
      'reports_count': reportsCount,
    };
  }
}
