class FamilyContact {
  const FamilyContact({required this.userId, required this.fullName, required this.email, this.phone, this.addedAt});
  final String userId;
  final String fullName;
  final String? email;
  final String? phone;
  final DateTime? addedAt;

  factory FamilyContact.fromJson(Map<String, dynamic> json) => FamilyContact(
        userId: '${json['userId'] ?? ''}',
        fullName: '${json['fullName'] ?? ''}',
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        addedAt: DateTime.tryParse('${json['addedAt'] ?? ''}'),
      );
}

class FamilyInvitation {
  const FamilyInvitation({
    required this.id,
    required this.status,
    this.inviterId,
    this.inviteeUserId,
    this.inviteeEmail,
    this.inviteePhone,
    this.expiresAt,
    this.createdAt,
  });
  final String id;
  final String status;
  final String? inviterId;
  final String? inviteeUserId;
  final String? inviteeEmail;
  final String? inviteePhone;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  factory FamilyInvitation.fromJson(Map<String, dynamic> json) => FamilyInvitation(
        id: '${json['id'] ?? ''}',
        status: '${json['status'] ?? ''}',
        inviterId: json['inviterId']?.toString(),
        inviteeUserId: json['inviteeUserId']?.toString(),
        inviteeEmail: json['inviteeEmail'] as String?,
        inviteePhone: json['inviteePhone'] as String?,
        expiresAt: DateTime.tryParse('${json['expiresAt'] ?? ''}'),
        createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
      );

  String get targetLabel => inviteeEmail ?? inviteePhone ?? inviteeUserId ?? '';
  bool get isPending => status == 'pending';
}
