import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/enums.dart';
import '../core/utils/formatters.dart';
import '../models/campus_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? auth, FirestoreService? db})
      : _auth = auth ?? AuthService(),
        _db = db ?? FirestoreService() {
    _subscription = _auth.authStateChanges.listen(_handleAuthChange);
  }

  final AuthService _auth;
  final FirestoreService _db;
  StreamSubscription<User?>? _subscription;

  User? _firebaseUser;
  UserModel? _profile;
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  User? get firebaseUser => _firebaseUser;
  UserModel? get profile => _profile;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;

  bool get isLoggedIn => _firebaseUser != null;

  bool get needsEmailVerification =>
      _firebaseUser != null && !_firebaseUser!.emailVerified;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void clearError() {
    _error = null;
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  Future<void> _handleAuthChange(User? user) async {
    _firebaseUser = user;
    if (user == null) {
      _profile = null;
      _initializing = false;
      notifyListeners();
      return;
    }

    try {
      final loaded = await _db.getUserProfile(user.uid);
      if (loaded != null) {
        _profile = loaded;
      }
    } catch (e) {
      _error = 'Gagal memuat profil: $e';
    }
    _initializing = false;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _error = null;
    _setBusy(true);
    try {
      final cred = await _auth.signIn(email: email, password: password);
      _firebaseUser = cred.user;
      if (cred.user != null) {
        final loaded = await _db.getUserProfile(cred.user!.uid);
        if (loaded != null) {
          _profile = loaded;
          if (loaded.isExpired && loaded.status == AccountStatus.active) {
            try {
              await _db.updateUserStatus(loaded.uid, AccountStatus.expired);
            } catch (_) {
              // abaikan kegagalan update status; UI tetap memakai cek tanggal
            }
          }
        }
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> register({
    required String nama,
    required String nim,
    required String email,
    required String password,
    required CampusModel campus,
    UserType userType = UserType.mahasiswa,
  }) async {
    _error = null;
    _setBusy(true);
    try {
      final cred = await _auth.register(email: email, password: password);
      final user = cred.user!;
      await user.updateDisplayName(nama.trim());

      final now = DateTime.now();
      final profile = UserModel(
        uid: user.uid,
        nim: nim.trim(),
        nama: nama.trim(),
        email: email.trim().toLowerCase(),
        role: UserRole.user,
        userType: userType,
        campusId: campus.id,
        campusName: campus.nama,
        status: AccountStatus.active,
        createdAt: now,
        expireAt: Formatters.addMonths(now, 6),
        emailVerified: false,
      );

      await _db.createUserProfile(profile);
      await _auth.sendEmailVerification();

      _firebaseUser = user;
      _profile = profile;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      return false;
    } catch (e) {
      _error = 'Gagal mendaftar: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> refreshEmailVerification() async {
    _error = null;
    _setBusy(true);
    try {
      await _auth.reload();
      final user = _auth.currentUser;
      _firebaseUser = user;
      if (user != null && user.emailVerified) {
        try {
          await _db.setEmailVerified(user.uid, true);
        } catch (_) {
          // abaikan, status verifikasi tetap terbaca dari Firebase Auth
        }
        final loaded = await _db.getUserProfile(user.uid);
        if (loaded != null) {
          _profile = loaded;
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Gagal mengecek verifikasi: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> resendVerificationEmail() async {
    _error = null;
    _setBusy(true);
    try {
      await _auth.sendEmailVerification();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      return false;
    } catch (e) {
      _error = 'Gagal mengirim email: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _error = null;
    _setBusy(true);
    try {
      await _auth.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      return false;
    } catch (e) {
      _error = 'Gagal mengirim email reset: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> deleteAccount({required String password}) async {
    _error = null;
    _setBusy(true);
    try {
      final user = _firebaseUser ?? _auth.currentUser;
      if (user == null) {
        _error = 'Sesi login tidak ditemukan. Silakan login ulang.';
        return false;
      }
      await _auth.reauthenticate(password: password);
      try {
        await _db.updateUserStatus(user.uid, AccountStatus.inactive);
      } catch (_) {
        // Lanjutkan penghapusan auth walau penandaan status gagal.
      }
      await _auth.deleteAccount();
      _firebaseUser = null;
      _profile = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      return false;
    } catch (e) {
      _error = 'Gagal menghapus akun: $e';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _firebaseUser = null;
    _profile = null;
    _error = null;
    notifyListeners();
  }

  Future<List<CampusModel>> fetchCampuses() => _db.getCampuses();

  Future<void> reloadProfile() async {
    final user = _firebaseUser ?? _auth.currentUser;
    if (user == null) return;
    try {
      final loaded = await _db.getUserProfile(user.uid);
      if (loaded != null) {
        _profile = loaded;
        notifyListeners();
      }
    } catch (e) {
      _error = 'Gagal memuat profil: $e';
      notifyListeners();
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'operation-not-allowed':
        return 'Metode login email/password belum diaktifkan.';
      case 'requires-recent-login':
        return 'Sesi sudah lama. Silakan login ulang lalu coba lagi.';
      default:
        return e.message ?? 'Terjadi kesalahan.';
    }
  }
}
