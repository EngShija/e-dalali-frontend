class User {
  final int id;
  final String name;
  final String email;
  final String? phoneNumber;
  final int? ownerId;
  final String role;
  final bool isBlocked;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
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
      ownerId: json['owner_id'] ?? (json['owner'] is Map ? json['owner']['id'] : null),
      role: json['role'],
      isBlocked: json['is_blocked'] ?? false,
    );
  }
}