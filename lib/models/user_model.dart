enum UserRole {
  admin,
  worker,
}

extension UserRoleX on UserRole {
  String get label => this == UserRole.admin ? 'Admin' : 'Worker';
}

class UserModel {
  final String id;
  final String username;
  final String password; // Demo only; JWT tokens used in future Django backend
  final String fullName;
  final UserRole role;
  final String mobileNumber;
  final String? workerId;

  const UserModel({
    required this.id,
    required this.username,
    required this.password,
    required this.fullName,
    required this.role,
    required this.mobileNumber,
    this.workerId,
  });

  UserModel copyWith({
    String? id,
    String? username,
    String? password,
    String? fullName,
    UserRole? role,
    String? mobileNumber,
    String? workerId,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      workerId: workerId ?? this.workerId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'full_name': fullName,
        'role': role.name,
        'mobile_number': mobileNumber,
        'worker_id': workerId,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        username: json['username'] as String,
        password: (json['password'] as String?) ?? '',
        fullName: json['full_name'] as String,
        role: json['role'] == 'admin' ? UserRole.admin : UserRole.worker,
        mobileNumber: json['mobile_number'] as String,
        workerId: json['worker_id'] as String?,
      );
}
