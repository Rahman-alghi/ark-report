import '../core/enums.dart';

class UserModel {
  final String uid;
  final String nim;
  final String nama;
  final String email;
  final UserRole role;
  final UserType userType;
  final String campusId;
  final String campusName;
  final AccountStatus status;
  final DateTime createdAt;
  final DateTime expireAt;
  final bool emailVerified;

  const UserModel({
    required this.uid,
    required this.nim,
    required this.nama,
    required this.email,
    required this.role,
    this.userType = UserType.mahasiswa,
    required this.campusId,
    this.campusName = '',
    required this.status,
    required this.createdAt,
    required this.expireAt,
    required this.emailVerified,
  });

  bool get isAdmin =>
      role == UserRole.admin || role == UserRole.superAdmin;

  bool get isSuperAdmin => role == UserRole.superAdmin;

  bool get isExpired => !isAdmin && DateTime.now().isAfter(expireAt);

  bool get isActive => status == AccountStatus.active && !isExpired;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      nim: (map['nim'] ?? '') as String,
      nama: (map['nama'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: UserRole.fromString(map['role'] as String?),
      userType: UserType.fromString(map['userType'] as String?),
      campusId: (map['campusId'] ?? '') as String,
      campusName: (map['campusName'] ?? '') as String,
      status: AccountStatus.fromString(map['status'] as String?),
      createdAt: _parseDate(map['createdAt']),
      expireAt: _parseDate(map['expireAt']),
      emailVerified: (map['emailVerified'] ?? false) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nim': nim,
      'nama': nama,
      'email': email,
      'role': role.name,
      'userType': userType.name,
      'campusId': campusId,
      'campusName': campusName,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'expireAt': expireAt.toIso8601String(),
      'emailVerified': emailVerified,
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
