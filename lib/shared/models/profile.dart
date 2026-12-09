class Profile {
  final String id;
  final String fullName;
  final String role;
  final String? avatarUrl;
  final List<Map<String, dynamic>> warehouseAccess; // Новое поле

  Profile({
    required this.id,
    required this.fullName,
    required this.role,
    this.avatarUrl,
    this.warehouseAccess = const [],
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      fullName: json['full_name'] ?? 'Без имени',
      role: json['role'] ?? 'employee',
      avatarUrl: json['avatar_url'],
      warehouseAccess: json['warehouse_access'] != null
          ? List<Map<String, dynamic>>.from(json['warehouse_access'])
          : [],
    );
  }
}