class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.familyCircleCompleted,
    this.phone,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final bool familyCircleCompleted;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: '${json['id'] ?? ''}',
      fullName: '${json['fullName'] ?? ''}',
      email: '${json['email'] ?? ''}',
      phone: json['phone'] is String ? json['phone'] as String : null,
      role: '${json['role'] ?? 'user'}',
      familyCircleCompleted: json['familyCircleCompleted'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': role,
        'familyCircleCompleted': familyCircleCompleted,
      };

  AuthUser copyWith({bool? familyCircleCompleted, String? fullName, String? phone}) {
    return AuthUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      role: role,
      familyCircleCompleted: familyCircleCompleted ?? this.familyCircleCompleted,
    );
  }
}
