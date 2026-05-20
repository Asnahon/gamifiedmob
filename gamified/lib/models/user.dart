class User {
  final int id;
  final String username;
  final String role;
  final int xp;
  final int level;

  User({
    required this.id,
    required this.username,
    required this.role,
    required this.xp,
    required this.level,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? json['Id'],
      username: json['username'] ?? json['Username'],
      role: json['role'] ?? json['Role'],
      xp: json['xp'] ?? json['XP'] ?? 0,
      level: json['level'] ?? json['Level'] ?? 1,
    );
  }
}
