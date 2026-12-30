import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';

import '../core/enums.dart';
import '../models/building_model.dart';
import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import 'cloudinary_service.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? db, CloudinaryService? cloudinary})
      : _db = db ??
            FirebaseFirestore.instanceFor(
              app: Firebase.app(),
              databaseId: firestoreDatabaseId,
            ),
        _cloudinary = cloudinary ?? CloudinaryService();

  /// Nama database Firestore project ini (bukan "(default)").
  static const String firestoreDatabaseId = 'default';

  final FirebaseFirestore _db;
  final CloudinaryService _cloudinary;

  // ---------------------------------------------------------------- Users
  Future<void> createUserProfile(UserModel user) {
    return _db.collection('users').doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.id, doc.data()!);
  }

  Future<void> setEmailVerified(String uid, bool value) {
    return _db.collection('users').doc(uid).update({'emailVerified': value});
  }

  Future<void> updateUserStatus(String uid, AccountStatus status) {
    return _db.collection('users').doc(uid).update({'status': status.name});
  }

  Future<List<UserModel>> getUsers() async {
    final snap = await _db.collection('users').get();
    final users = snap.docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .toList();
    users.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
    return users;
  }

  Future<UserModel?> findUserByEmail(String email) async {
    final snap = await _db
        .collection('users')
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(5)
        .get();
    if (snap.docs.isEmpty) return null;
    final users = snap.docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .toList();
    final active = users
        .where((user) => user.status == AccountStatus.active)
        .toList();
    return active.isNotEmpty ? active.first : users.first;
  }

  Future<void> promoteToAdmin({
    required String uid,
    required CampusModel campus,
  }) {
    return _db.collection('users').doc(uid).update({
      'role': UserRole.admin.name,
      'campusId': campus.id,
      'campusName': campus.nama,
    });
  }

  Future<void> demoteToUser(String uid) {
    return _db.collection('users').doc(uid).update({
      'role': UserRole.user.name,
    });
  }

  // ------------------------------------------------------------- Campuses
  Future<List<CampusModel>> getCampuses() async {
    final snap = await _db.collection('campuses').orderBy('nama').get();
    return snap.docs
        .map((doc) => CampusModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<CampusModel?> getCampus(String campusId) async {
    final doc = await _db.collection('campuses').doc(campusId).get();
    if (!doc.exists) return null;
    return CampusModel.fromMap(doc.id, doc.data()!);
  }

  Future<void> saveCampus({String? id, required CampusModel campus}) {
    final doc = id == null
        ? _db.collection('campuses').doc()
        : _db.collection('campuses').doc(id);
    return doc.set(campus.toMap());
  }

  Future<void> deleteCampus(String campusId) {
    return _db.collection('campuses').doc(campusId).delete();
  }

  // ------------------------------------------------------------ Buildings
  Future<List<BuildingModel>> getBuildings(String campusId) async {
    final snap = await _db
        .collection('buildings')
        .where('campusId', isEqualTo: campusId)
        .get();
    final buildings = snap.docs
        .map((doc) => BuildingModel.fromMap(doc.id, doc.data()))
        .toList();
    buildings.sort((a, b) => a.nama.compareTo(b.nama));
    return buildings;
  }

  Future<void> addBuilding({
    required String campusId,
    required String nama,
  }) {
    return _db.collection('buildings').add({
      'campusId': campusId,
      'nama': nama.trim(),
    });
  }

  Future<void> updateBuilding({required String id, required String nama}) {
    return _db.collection('buildings').doc(id).update({'nama': nama.trim()});
  }

  Future<void> deleteBuilding(String id) {
    return _db.collection('buildings').doc(id).delete();
  }

  // ---------------------------------------------------------------- Reports
  Future<String> createReport({
    required ReportModel report,
    XFile? photo,
  }) async {
    var photoUrl = report.photoUrl;
    if (photo != null) {
      photoUrl = await _cloudinary.uploadImage(photo);
    }
    final ref = _db.collection('reports').doc();
    await ref.set(report.copyWith(photoUrl: photoUrl).toMap());
    return ref.id;
  }

  Future<List<ReportModel>> getMyReports(String uid) async {
    final snap = await _db
        .collection('reports')
        .where('reporterId', isEqualTo: uid)
        .get();
    return _sorted(snap.docs);
  }

  Future<List<ReportModel>> getCampusReports(String campusId) async {
    final snap = await _db
        .collection('reports')
        .where('campusId', isEqualTo: campusId)
        .get();
    return _sorted(snap.docs);
  }

  Future<List<ReportModel>> getAllReports() async {
    final snap = await _db.collection('reports').get();
    return _sorted(snap.docs);
  }

  Future<ReportModel?> getReport(String reportId) async {
    final doc = await _db.collection('reports').doc(reportId).get();
    if (!doc.exists) return null;
    return ReportModel.fromMap(doc.id, doc.data()!);
  }

  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
    required String adminNote,
    required String handlerId,
    required String handlerName,
  }) {
    return _db.collection('reports').doc(reportId).update({
      'status': status.name,
      'adminNote': adminNote.trim(),
      'handlerId': handlerId,
      'handlerName': handlerName,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  // --------------------------------------------------------------- Comments
  Future<List<CommentModel>> getComments(String reportId) async {
    final snap = await _db
        .collection('reports')
        .doc(reportId)
        .collection('comments')
        .get();
    final comments = snap.docs
        .map((doc) => CommentModel.fromMap(doc.id, doc.data()))
        .toList();
    comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return comments;
  }

  Future<void> addComment({
    required String reportId,
    required CommentModel comment,
  }) {
    final ref = _db
        .collection('reports')
        .doc(reportId)
        .collection('comments')
        .doc();
    return ref.set(comment.toMap());
  }

  List<ReportModel> _sorted(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final reports = docs
        .map((doc) => ReportModel.fromMap(doc.id, doc.data()))
        .toList();
    reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reports;
  }
}
