class User {
  final int id;
  final String name;
  final String email;
  final String? phoneNumber;
  final String? bankAccountNumber;
  final String? mobileMoneyNumber;
  final int? ownerId;
  final String role;
  final bool isBlocked;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.bankAccountNumber,
    this.mobileMoneyNumber,
    this.ownerId,
    required this.role,
    required this.isBlocked,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phoneNumber: json['phone_number'],
      bankAccountNumber: json['bank_account_number'],
      mobileMoneyNumber: json['mobile_money_number'],
      ownerId: json['owner_id'] ??
          (json['owner'] is Map ? json['owner']['id'] : null),
      role: json['role'],
      isBlocked: (() {
        final v = json['is_blocked'];
        if (v == null) return false;
        if (v is bool) return v;
        if (v is int) return v != 0;
        if (v is String) {
          final lower = v.toLowerCase();
          return lower == '1' || lower == 'true' || lower == 'yes';
        }
        return false;
      })(),
    );
  }
}
