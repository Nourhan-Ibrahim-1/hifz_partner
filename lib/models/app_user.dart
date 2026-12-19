class AppUser {
  final String uid;
  final String name;
  final String email;
  final String inviteCode;
  final String? partnerId;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.inviteCode,
    this.partnerId,
  });

  factory AppUser.fromJson(String uid, Map<String, dynamic> json) {
    return AppUser(
      uid: uid,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      inviteCode: json['inviteCode'] as String? ?? '',
      partnerId: json['partnerId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'inviteCode': inviteCode,
        'partnerId': partnerId,
      };
}