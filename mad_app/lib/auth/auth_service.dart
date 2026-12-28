import '../admin/admin_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../admin/admin_credentials.dart';
import '../admin/admin_data.dart';
import '../controllers/app_controller.dart';
import '../database/local_profile.dart';
import '../data/live_sync.dart';

/// A signed-in PrePeer user (Firebase Auth account + Firestore profile).
class AppUser {
  final String id; // Firebase uid
  final String name;
  final String email;
  final String role; // 'student' or 'admin' (mentor is a mode, not a role)
  final bool isVerified;
  final String dept;
  final String semester;
  final String roll;
  final String lastMode; // 'student' | 'mentor'
  final String mentorStatus; // 'none' | 'pending' | 'approved' | 'rejected'
  final int openIn; // 0 last used, 1 student, 2 mentor
  final String rejectReason;
  final String cgpa;
  final String bio;
  final bool isDemo;
  final bool banned;
  final String banReason;

  const AppUser({
    this.banned = false,
    this.banReason = '',
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isVerified,
    this.dept = '',
    this.semester = '',
    this.roll = '',
    this.lastMode = 'student',
    this.mentorStatus = 'none',
    this.openIn = 0,
    this.rejectReason = '',
    this.cgpa = '',
    this.bio = '',
    this.isDemo = false,
  });

  /// What is kept in the phone's local storage (never the password).
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'isVerified': isVerified,
        'dept': dept,
        'semester': semester,
        'roll': roll,
        'lastMode': lastMode,
        'mentorStatus': mentorStatus,
        'openIn': openIn,
        'rejectReason': rejectReason,
        'cgpa': cgpa,
        'bio': bio,
        'isDemo': isDemo,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? '',
        email: (j['email'] as String?) ?? '',
        role: (j['role'] as String?) ?? 'student',
        isVerified: (j['isVerified'] as bool?) ?? false,
        dept: (j['dept'] as String?) ?? '',
        semester: (j['semester'] as String?) ?? '',
        roll: (j['roll'] as String?) ?? '',
        lastMode: (j['lastMode'] as String?) ?? 'student',
        mentorStatus: (j['mentorStatus'] as String?) ?? 'none',
        openIn: (j['openIn'] as num?)?.toInt() ?? 0,
        rejectReason: (j['rejectReason'] as String?) ?? '',
        cgpa: (j['cgpa'] as String?) ?? '',
        bio: (j['bio'] as String?) ?? '',
        isDemo: (j['isDemo'] as bool?) ?? false,
      );
}

enum LoginStatus { success, noAccount, wrongPassword, wrongRole, notVerified }

class LoginResult {
  final LoginStatus status;
  final AppUser? user;
  const LoginResult(this.status, [this.user]);
}

/// A readable error for the screens ("Could not create account: ..." in a snackbar).
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}

/// All account work goes through Firebase:
/// * Firebase Authentication: sign up, log in, verification email, password reset.
/// * Cloud Firestore `users/{uid}`: profile, role, mode and mentor status.
/// * Cloud Firestore `mentorApplications`: mentor requests the admin approves.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _apps =>
      _db.collection('mentorApplications');

  /// True once Firebase.initializeApp has run (false in widget tests).
  bool get isReady => Firebase.apps.isNotEmpty;
  bool get isSignedIn => isReady && _auth.currentUser != null;

  // ---------- helpers ----------
  String _normalize(String email) => email.trim().toLowerCase();

  bool isAdminEmail(String email) => _normalize(email) == kAdminEmail;

  String _msg(FirebaseException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email already exists. Please log in.';
      case 'invalid-email':
        return 'This email address is not valid.';
      case 'weak-password':
        return 'Choose a stronger password (at least 8 characters).';
      case 'network-request-failed':
        return 'No internet connection. Try again.';
      case 'too-many-requests':
        return 'Too many requests from this network. Please wait a minute and try again.';
      case 'quota-exceeded':
      case 'resource-exhausted':
        return 'Email sending limit reached for now. Please wait a few minutes and try again.';
      case 'requires-recent-login':
        return 'For your safety, log out, log in again, then try once more.';
      case 'permission-denied':
        return 'You are not allowed to do this. Check the Firestore rules.';
      case 'unavailable':
        return 'Firebase is not reachable right now. Try again.';
      default:
        return e.message ?? 'Something went wrong. Try again.';
    }
  }

  AppUser _fromDoc(String uid, Map<String, dynamic>? d, User? u) {
    final email = _normalize((d?['email'] as String?) ?? u?.email ?? '');
    final rawRole = (d?['role'] as String?) ?? 'student';
    final role = email == kAdminEmail ? 'admin' : rawRole;
    return AppUser(
      id: uid,
      name: (d?['name'] as String?) ?? u?.displayName ?? '',
      email: email,
      role: role,
      isVerified: (u?.emailVerified ?? false) || role == 'admin',
      dept: (d?['dept'] as String?) ?? '',
      semester: (d?['semester'] as String?) ?? '',
      roll: (d?['roll'] as String?) ?? '',
      lastMode: (d?['lastMode'] as String?) ?? 'student',
      mentorStatus: (d?['mentorStatus'] as String?) ?? 'none',
      openIn: (d?['openIn'] as num?)?.toInt() ?? 0,
      rejectReason: (d?['rejectReason'] as String?) ?? '',
      cgpa: (d?['cgpa'] as String?) ?? '',
      bio: (d?['bio'] as String?) ?? '',
      isDemo: (d?['isDemo'] as bool?) ?? false,
      banned: (d?['banned'] as bool?) ?? false,
      banReason: (d?['banReason'] as String?) ?? '',
    );
  }

  /// Reads the Firestore profile of [u], creating a basic one if it is missing.
  Future<AppUser> _load(User u) async {
    final ref = _users.doc(u.uid);
    final snap = await ref.get();
    final email = _normalize(u.email ?? '');
    if (!snap.exists) {
      final isAdmin = email == kAdminEmail;
      final basic = {
        'name': isAdmin
            ? kAdminName
            : (u.displayName ?? email.split('@').first),
        'email': email,
        'role': isAdmin ? 'admin' : 'student',
        'dept': '',
        'semester': '',
        'roll': '',
        'lastMode': 'student',
        'mentorStatus': 'none',
        'openIn': 0,
        'cgpa': '',
        'bio': '',
        'isDemo': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await ref.set(basic);
      return _fromDoc(u.uid, basic, u);
    }
    return _fromDoc(u.uid, snap.data(), u);
  }

  Future<void> _update(String uid, Map<String, dynamic> data) async {
    try {
      await _users.doc(uid).set(data, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  // ---------- sign up ----------
  Future<bool> emailExists(String email) async => false;

  /// Human-readable reason when the last verification email attempt failed.
  String? lastVerificationError;

  /// Sends a verification email with backoff + jitter on transient or rate-limit
  /// errors. Returns true if Firebase accepted the send request.
  Future<bool> _sendVerificationWithRetry(
    User u, {
    bool throwOnFailure = false,
  }) async {
    const retryableCodes = {
      'too-many-requests',
      'quota-exceeded',
      'resource-exhausted',
      'network-request-failed',
      'unavailable',
      'internal-error',
    };
    final maxAttempts = throwOnFailure ? 2 : 3;
    lastVerificationError = null;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        await u.sendEmailVerification();
        lastVerificationError = null;
        return true;
      } on FirebaseAuthException catch (e) {
        lastVerificationError = _msg(e);
        if (attempt < maxAttempts - 1 && retryableCodes.contains(e.code)) {
          // Stagger retries with jitter so concurrent signups on the same IP
          // do not retry in lockstep.
          final jitterMs = (u.uid.hashCode.abs() % 1500);
          final delayMs = (attempt == 0 ? 2000 : 5000) + jitterMs;
          await Future<void>.delayed(Duration(milliseconds: delayMs));
          continue;
        }
        if (throwOnFailure) throw AuthFailure(lastVerificationError!);
        return false;
      } on FirebaseException catch (e) {
        lastVerificationError = _msg(e);
        if (attempt < maxAttempts - 1 && retryableCodes.contains(e.code)) {
          final jitterMs = (u.uid.hashCode.abs() % 1500);
          final delayMs = (attempt == 0 ? 2000 : 5000) + jitterMs;
          await Future<void>.delayed(Duration(milliseconds: delayMs));
          continue;
        }
        if (throwOnFailure) throw AuthFailure(lastVerificationError!);
        return false;
      }
    }
    return false;
  }

  /// Creates the Firebase Auth + Firestore user record and attempts to send
  /// the verification email. Returns `true` if the verification email was sent,
  /// or `false` if the account was created but email sending was rate-limited
  /// or temporarily unavailable (so the user can still proceed to VerifyEmailScreen).
  Future<bool> registerUser({
    required String name,
    required String email,
    required String password,
    required String role, // 'student' or 'mentor' (chosen on "Start as")
    String dept = '',
    String semester = '',
    String roll = '',
    String cgpa = '',
    String bio = '',
  }) async {
    final normalized = _normalize(email);
    if (normalized == kAdminEmail) {
      throw const AuthFailure('This email is reserved for PrePeer staff.');
    }
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: normalized, password: password);
      final u = cred.user!;
      await u.updateDisplayName(name.trim());
      final userData = {
        'name': name.trim(),
        'email': normalized,
        'role': 'student',
        'dept': dept,
        'semester': semester,
        'roll': roll,
        'lastMode': 'student',
        'mentorStatus': role == 'mentor' ? 'pending' : 'none',
        'openIn': 0,
        'cgpa': cgpa.trim(),
        'bio': bio.trim(),
        'isDemo': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _users.doc(u.uid).set(userData);
      return await _sendVerificationWithRetry(u);
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Sends a real mentor verification application (course, grade, CGPA, bio,
  /// and uploaded transcript/result proof URL) for admin approval.
  Future<void> submitMentorApplication({
    required String code,
    required String courseName,
    required String grade,
    required String teacher,
    String cgpa = '',
    String bio = '',
    String? proofUrl,
    String? proofFileName,
    String? proofMimeType,
    int? proofSizeBytes,
    String courseSemester = '',
  }) async {
    final u = _auth.currentUser;
    if (u == null) return;
    try {
      final userSnap = await _users.doc(u.uid).get();
      final p = userSnap.data() ?? {};
      final finalCgpa = cgpa.trim().isNotEmpty ? cgpa.trim() : ((p['cgpa'] as String?) ?? '');
      final finalBio = bio.trim().isNotEmpty ? bio.trim() : ((p['bio'] as String?) ?? '');

      await _apps.add({
        'uid': u.uid,
        'name': p['name'] ?? u.displayName ?? '',
        'roll': p['roll'] ?? '',
        'dept': p['dept'] ?? '',
        'semester': p['semester'] ?? '',
        'courseSemester': courseSemester,
        'code': code,
        'courseName': courseName,
        'grade': grade,
        'teacher': teacher,
        'cgpa': finalCgpa,
        'bio': finalBio,
        'proofUrl': proofUrl,
        'proofFileName': proofFileName,
        'proofMimeType': proofMimeType,
        'proofSizeBytes': proofSizeBytes,
        'status': 'pending',
        'isDemo': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // An approved mentor adding another course stays approved.
      final approved = p['mentorStatus'] == 'approved';
      final userUpdate = <String, dynamic>{
        if (!approved) 'mentorStatus': 'pending',
        if (finalCgpa.isNotEmpty) 'cgpa': finalCgpa,
        if (finalBio.isNotEmpty) 'bio': finalBio,
        'isDemo': false,
      };
      if (!userSnap.exists) {
        userUpdate['role'] = 'student';
        userUpdate['email'] = _normalize(u.email ?? '');
        userUpdate['name'] = u.displayName ?? _normalize(u.email ?? '').split('@').first;
        userUpdate['createdAt'] = FieldValue.serverTimestamp();
      }
      await _users.doc(u.uid).set(userUpdate, SetOptions(merge: true));

      if (!approved) AppController.to.updateMentorStatus('pending');
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  // ---------- verify ----------
  Future<void> resendVerification() async {
    final u = _auth.currentUser;
    if (u == null) {
      throw const AuthFailure(
          'Please log in with your email and password first to resend the verification email.');
    }
    try {
      await u.reload();
      final refreshed = _auth.currentUser;
      if (refreshed == null) {
        throw const AuthFailure(
            'Please log in with your email and password first to resend the verification email.');
      }
      if (refreshed.emailVerified) return;
      await _sendVerificationWithRetry(refreshed, throwOnFailure: true);
    } on AuthFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Checks with Firebase whether the email link was opened.
  /// Returns 1 when verified, 0 when not yet.
  Future<int> markVerified(String email) async {
    final u = _auth.currentUser;
    if (u == null) return 0;
    await u.reload();
    return (_auth.currentUser?.emailVerified ?? false) ? 1 : 0;
  }

  // ---------- login ----------
  Future<LoginResult> login({
    required String email,
    required String password,
    String? role,
  }) async {
    UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(
          email: _normalize(email), password: password);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return const LoginResult(LoginStatus.noAccount);
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-email':
        case 'user-disabled':
          return const LoginResult(LoginStatus.wrongPassword);
        default:
          throw AuthFailure(_msg(e));
      }
    }
    try {
      final u = cred.user!;
      await u.reload();
      final user = await _load(_auth.currentUser!);
      if (!user.isVerified) return LoginResult(LoginStatus.notVerified, user);
      AppController.to.setUser(user);
      await LocalProfile.instance.save(user.toJson());
      return LoginResult(LoginStatus.success, user);
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Authenticates the single hardcoded admin account (`admin@prepeer.app`).
  /// Auto-provisions the Firebase Auth + Firestore admin record on first login
  /// if not yet created in the target Firebase project.
  Future<LoginResult> loginAsAdmin({
    required String email,
    required String password,
  }) async {
    final normalized = _normalize(email);
    if (normalized != kAdminEmail || password != kAdminPassword) {
      return const LoginResult(LoginStatus.wrongPassword);
    }
    try {
      final res = await login(email: normalized, password: password);
      if (res.status == LoginStatus.success && res.user != null) {
        if (res.user!.role != 'admin') {
          await _update(res.user!.id, {'role': 'admin', 'name': kAdminName, 'isDemo': false});
          final refreshed = await _load(_auth.currentUser!);
          AppController.to.setUser(refreshed);
          return LoginResult(LoginStatus.success, refreshed);
        }
        return res;
      }
      if (res.status == LoginStatus.noAccount ||
          res.status == LoginStatus.wrongPassword) {
        // Provision the hardcoded admin account in Firebase on first use.
        final cred = await _auth.createUserWithEmailAndPassword(
          email: kAdminEmail,
          password: kAdminPassword,
        );
        final u = cred.user!;
        await u.updateDisplayName(kAdminName);
        final adminDoc = {
          'name': kAdminName,
          'email': kAdminEmail,
          'role': 'admin',
          'dept': 'Administration',
          'semester': '',
          'roll': '',
          'lastMode': 'student',
          'mentorStatus': 'none',
          'openIn': 0,
          'cgpa': '',
          'bio': '',
          'isDemo': false,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await _users.doc(u.uid).set(adminDoc);
        final adminUser = _fromDoc(u.uid, adminDoc, u);
        AppController.to.setUser(adminUser);
        return LoginResult(LoginStatus.success, adminUser);
      }
      return res;
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  // ---------- session ----------
  Future<void> saveSession(String userId) async {}

  /// The logged-in user (verified, or admin), or null.
  Future<AppUser?> getSessionUser() async {
    if (!isSignedIn) return null;
    try {
      await _auth.currentUser!.reload();
      final user = await _load(_auth.currentUser!);
      if (user.isVerified) {
        AppController.to.setUser(user);
        await LocalProfile.instance.save(user.toJson());
        return user;
      }
      return null;
    } on FirebaseException catch (e) {
      // Offline: Firebase still has the login, so open with the saved profile.
      const offline = {'network-request-failed', 'unavailable', 'deadline-exceeded'};
      if (offline.contains(e.code)) return _cachedUser();
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<AppUser?> _cachedUser() async {
    final saved = await LocalProfile.instance.load();
    final uid = _auth.currentUser?.uid;
    if (saved == null || uid == null || saved['id'] != uid) return null;
    final user = AppUser.fromJson(saved);
    if (!user.isVerified) return null;
    AppController.to.setUser(user);
    return user;
  }

  Future<void> clearSession() async {
    LiveSync.I.stop();
    if (isReady) await _auth.signOut();
    await LocalProfile.instance.clear();
    AppController.to.clear();
  }

  // ---------- account settings ----------
  Future<bool> changePassword({
    required String userId,
    required String current,
    required String next,
  }) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) return false;
    try {
      await u.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: u.email!, password: current));
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') return false;
      throw AuthFailure(_msg(e));
    }
    try {
      await u.updatePassword(next);
      return true;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Deletes the account for good (blocked for `isDemo: true`): asks for the
  /// password again, cancels open sessions, then removes the public mentor
  /// profile, the Firestore profile and the Firebase account.
  Future<void> deleteUser(String userId, {String password = ''}) async {
    final u = _auth.currentUser;
    try {
      final snap = await _users.doc(userId).get();
      if (snap.exists && (snap.data()?['isDemo'] as bool? ?? false)) {
        throw const AuthFailure('Demo accounts are protected and cannot be deleted.');
      }
      if (u != null && u.email != null) {
        try {
          await u.reauthenticateWithCredential(
              EmailAuthProvider.credential(email: u.email!, password: password));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
            throw const AuthFailure('That password is not correct.');
          }
          rethrow;
        }
      }
      LiveSync.I.stop();
      for (final side in const [
        ('studentId', 'studentCancelled'),
        ('mentorId', 'mentorCancelled'),
      ]) {
        final q = await _db.collection('bookings').where(side.$1, isEqualTo: userId).get();
        for (final b in q.docs) {
          final s = b.data()['status'];
          if (s == 'pending' || s == 'accepted') {
            await b.reference.update({
              'status': side.$2,
              'timeProposed': false,
              'cancelReason': 'Account deleted',
              'updatedAt': Timestamp.now(),
            });
          }
        }
      }
      await _db.collection('mentors').doc(userId).delete();
      await _users.doc(userId).delete();
      await u?.delete();
      await LocalProfile.instance.clear();
      AppController.to.clear();
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  // ---------- profile, mode, reset ----------
  Future<AppUser?> getUser(String id) async {
    final snap = await _users.doc(id).get();
    if (!snap.exists) return null;
    final u = _auth.currentUser;
    return _fromDoc(id, snap.data(), u?.uid == id ? u : null);
  }

  Future<AppUser?> getUserByEmail(String email) async {
    final u = _auth.currentUser;
    if (u == null || _normalize(u.email ?? '') != _normalize(email)) return null;
    return _load(u);
  }

  Future<void> updateProfile({
    required String userId,
    required String name,
    required String dept,
    required String semester,
  }) async {
    await _update(userId, {'name': name.trim(), 'dept': dept, 'semester': semester});
    await _auth.currentUser?.updateDisplayName(name.trim());
  }

  Future<void> setLastMode(String userId, String mode) =>
      _update(userId, {'lastMode': mode});

  Future<void> setMentorStatus(String userId, String status) {
    AppController.to.updateMentorStatus(status);
    return _update(userId, {'mentorStatus': status});
  }

  Future<void> setOpenIn(String userId, int value) =>
      _update(userId, {'openIn': value});

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: _normalize(email));
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  Future<bool> resetPassword({required String email, required String newPassword}) async {
    await sendPasswordReset(email);
    return true;
  }

  // ---------- developer check (debug builds only) ----------
  Future<String> debugDump() async {
    if (!kDebugMode) return 'Unavailable in release builds.';
    final u = isReady ? _auth.currentUser : null;
    return 'Accounts are stored in Firebase.\n'
        'Signed in now: ${u?.email ?? 'nobody'}';
  }

  // ---------- admin: mentor applications & users ----------
  static String _initials(String name) {
    final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    if (p.length == 1) return p.first[0].toUpperCase();
    return (p.first[0] + p.last[0]).toUpperCase();
  }

  static String _ago(Timestamp? t) {
    if (t == null) return 'Just now';
    final d = DateTime.now().difference(t.toDate());
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }

  /// All mentor applications from Firestore, newest first.
  Future<List<MentorApplication>> fetchApplications() async {
    try {
      final q = await _apps.orderBy('createdAt', descending: true).get();
      return q.docs.map((doc) {
        final d = doc.data();
        final name = (d['name'] as String?) ?? '';
        final status = switch (d['status']) {
          'approved' => AppStatus.approved,
          'rejected' => AppStatus.rejected,
          _ => AppStatus.pending,
        };
        return MentorApplication(
          name: name,
          initials: _initials(name),
          roll: (d['roll'] as String?) ?? '',
          dept: (d['dept'] as String?) ?? '',
          semester: (d['semester'] as String?) ?? '',
          code: (d['code'] as String?) ?? '',
          courseName: (d['courseName'] as String?) ?? '',
          grade: (d['grade'] as String?) ?? '',
          teacher: (d['teacher'] as String?) ?? '',
          ago: _ago(d['createdAt'] as Timestamp?),
          cgpa: (d['cgpa'] as String?) ?? '',
          bio: (d['bio'] as String?) ?? '',
          proofUrl: d['proofUrl'] as String?,
          proofFileName: d['proofFileName'] as String?,
          proofMimeType: d['proofMimeType'] as String?,
          proofSizeBytes: (d['proofSizeBytes'] as num?)?.toInt(),
          isDemo: (d['isDemo'] as bool?) ?? false,
          status: status,
        )
          ..docId = doc.id
          ..uid = d['uid'] as String?
          ..reason = d['reason'] as String?;
      }).toList();
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Fetches real Firestore user profiles for AdminUsersTab.
  Future<List<AdminUserRecord>> fetchUsers() async {
    try {
      final q = await _users.get();
      return q.docs.map((doc) {
        final d = doc.data();
        return AdminUserRecord(
          id: doc.id,
          name: (d['name'] as String?) ?? '',
          email: (d['email'] as String?) ?? '',
          role: (d['role'] as String?) ?? 'student',
          dept: (d['dept'] as String?) ?? '',
          semester: (d['semester'] as String?) ?? '',
          mentorStatus: (d['mentorStatus'] as String?) ?? 'none',
          isDemo: (d['isDemo'] as bool?) ?? false,
          banned: (d['banned'] as bool?) ?? false,
          warnings: (d['warnings'] as List?)?.length ?? 0,
        );
      }).toList();
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }

  /// Approves or rejects an application and updates the mentor's status.
  Future<void> decideApplication(
    MentorApplication app, {
    required bool approved,
    String? reason,
    String? bannerReason,
  }) async {
    if (app.docId == null || app.isDemo) return; // demo data stays local
    try {
      // Rejecting an extra course must not remove an already approved mentor.
      var keep = false;
      if (!approved && app.uid != null) {
        final others = await _apps.where('uid', isEqualTo: app.uid).get();
        keep = others.docs.any((d) => d.id != app.docId && d.data()['status'] == 'approved');
      }
      final batch = _db.batch();
      batch.update(_apps.doc(app.docId), {
        'status': approved ? 'approved' : 'rejected',
        'reason': reason,
        'decidedAt': FieldValue.serverTimestamp(),
      });
      if (app.uid != null && !keep) {
        batch.set(
            _users.doc(app.uid),
            {
              'mentorStatus': approved ? 'approved' : 'rejected',
              'rejectReason': approved ? '' : (bannerReason ?? reason ?? ''),
            },
            SetOptions(merge: true));
      }
      await batch.commit();
      // Students can find the mentor right away.
      if (approved && app.uid != null) {
        await AdminService(_db).publishMentor(app.uid!, newApplication: app.docId);
      }
    } on FirebaseException catch (e) {
      throw AuthFailure(_msg(e));
    }
  }
}
