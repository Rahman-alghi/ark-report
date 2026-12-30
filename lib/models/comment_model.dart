import '../core/enums.dart';

class CommentModel {
  final String id;
  final String authorId;
  final String authorName;
  final UserRole authorRole;
  final String message;
  final DateTime createdAt;

  const CommentModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.message,
    required this.createdAt,
  });

  factory CommentModel.fromMap(String id, Map<String, dynamic> map) {
    return CommentModel(
      id: id,
      authorId: (map['authorId'] ?? '') as String,
      authorName: (map['authorName'] ?? '') as String,
      authorRole: UserRole.fromString(map['authorRole'] as String?),
      message: (map['message'] ?? '') as String,
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'authorRole': authorRole.name,
      'message': message,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
