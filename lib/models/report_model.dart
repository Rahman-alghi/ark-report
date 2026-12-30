import '../core/enums.dart';

class ReportModel {
  final String id;
  final String reporterId;
  final String reporterName;
  final String campusId;
  final String campusName;
  final String buildingId;
  final String buildingName;
  final String roomLocation;
  final ReportCategory category;
  final UrgencyLevel urgency;
  final String description;
  final String photoUrl;
  final ReportStatus status;
  final String adminNote;
  final String handlerId;
  final String handlerName;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReportModel({
    required this.id,
    required this.reporterId,
    this.reporterName = '',
    required this.campusId,
    this.campusName = '',
    required this.buildingId,
    this.buildingName = '',
    required this.roomLocation,
    required this.category,
    required this.urgency,
    required this.description,
    this.photoUrl = '',
    this.status = ReportStatus.baru,
    this.adminNote = '',
    this.handlerId = '',
    this.handlerName = '',
    required this.createdAt,
    required this.updatedAt,
  });

  factory ReportModel.fromMap(String id, Map<String, dynamic> map) {
    return ReportModel(
      id: id,
      reporterId: (map['reporterId'] ?? '') as String,
      reporterName: (map['reporterName'] ?? '') as String,
      campusId: (map['campusId'] ?? '') as String,
      campusName: (map['campusName'] ?? '') as String,
      buildingId: (map['buildingId'] ?? '') as String,
      buildingName: (map['buildingName'] ?? '') as String,
      roomLocation: (map['roomLocation'] ?? '') as String,
      category: ReportCategory.fromString(map['category'] as String?),
      urgency: UrgencyLevel.fromString(map['urgency'] as String?),
      description: (map['description'] ?? '') as String,
      photoUrl: (map['photoUrl'] ?? '') as String,
      status: ReportStatus.fromString(map['status'] as String?),
      adminNote: (map['adminNote'] ?? '') as String,
      handlerId: (map['handlerId'] ?? '') as String,
      handlerName: (map['handlerName'] ?? '') as String,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reporterId': reporterId,
      'reporterName': reporterName,
      'campusId': campusId,
      'campusName': campusName,
      'buildingId': buildingId,
      'buildingName': buildingName,
      'roomLocation': roomLocation,
      'category': category.name,
      'urgency': urgency.name,
      'description': description,
      'photoUrl': photoUrl,
      'status': status.name,
      'adminNote': adminNote,
      'handlerId': handlerId,
      'handlerName': handlerName,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  ReportModel copyWith({
    String? buildingId,
    String? buildingName,
    String? roomLocation,
    ReportCategory? category,
    UrgencyLevel? urgency,
    String? description,
    String? photoUrl,
    ReportStatus? status,
    String? adminNote,
    String? handlerId,
    String? handlerName,
    DateTime? updatedAt,
  }) {
    return ReportModel(
      id: id,
      reporterId: reporterId,
      reporterName: reporterName,
      campusId: campusId,
      campusName: campusName,
      buildingId: buildingId ?? this.buildingId,
      buildingName: buildingName ?? this.buildingName,
      roomLocation: roomLocation ?? this.roomLocation,
      category: category ?? this.category,
      urgency: urgency ?? this.urgency,
      description: description ?? this.description,
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      adminNote: adminNote ?? this.adminNote,
      handlerId: handlerId ?? this.handlerId,
      handlerName: handlerName ?? this.handlerName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
