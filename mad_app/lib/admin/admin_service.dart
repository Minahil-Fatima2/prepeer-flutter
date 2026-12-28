import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/when.dart';
import 'admin_data.dart';

/// Everything the signed-in admin does in Firestore besides approving.
class AdminService {
  final FirebaseFirestore db;
  AdminService([FirebaseFirestore? db]) : db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => db.collection('users');
  CollectionReference<Map<String, dynamic>> get _mentors => db.collection('mentors');
  CollectionReference<Map<String, dynamic>> get _reports => db.collection('reports');
  CollectionReference<Map<String, dynamic>> get _apps =>
      db.collection('mentorApplications');

  static String _str(Object? v) => v is String ? v : '';

  // ------------------------------------------------- mentors students can see
  /// Makes sure every approved mentor has a public profile, so students find
  /// them even before the mentor opens the app again.
  Future<void> publishApprovedMentors() async {
    final apps = await _apps.where('status', isEqualTo: 'approved').get();
    final ids = <String>{
      for (final d in apps.docs)
        if (d.data()['isDemo'] != true && _str(d.data()['uid']).isNotEmpty)
          _str(d.data()['uid'])
    };
    for (final id in ids) {
      await publishMentor(id);
    }
  }

  /// Creates the public profile, or adds a newly approved course to it.
  Future<void> publishMentor(String uid, {String? newApplication}) async {
    final user = (await _users.doc(uid).get()).data();
    if (user == null || user['banned'] == true) return;
    final ref = _mentors.doc(uid);
    final current = (await ref.get()).data();
    if (current != null && newApplication == null) return;

    final apps = await _apps.where('uid', isEqualTo: uid).get();
    final edits = Map<String, dynamic>.from(user['courseEdits'] ?? const {});
    final courses = <Map<String, dynamic>>[
      for (final c in (current?['courses'] as List? ?? const []))
        Map<String, dynamic>.from(c as Map)
    ];
    for (final doc in apps.docs) {
      final a = doc.data();
      if (a['status'] != 'approved') continue;
      if (current != null && doc.id != newApplication) continue;
      final e = Map<String, dynamic>.from(edits[doc.id] ?? const {});
      if (e['deleted'] == true || e['active'] == false) continue;
      final code = _str(e['code']).isEmpty ? _str(a['code']) : _str(e['code']);
      courses.removeWhere((c) => c['code'] == code);
      courses.add({
        'code': code,
        'name': _str(e['name']).isEmpty ? _str(a['courseName']) : _str(e['name']),
        'teacher': e['teacher'] is String ? _str(e['teacher']) : _str(a['teacher']),
        'grade': _str(a['grade']),
        'semester': _str(a['courseSemester']).isEmpty
            ? _str(a['semester'])
            : _str(a['courseSemester']),
      });
    }
    if (courses.isEmpty) return;
    await ref.set({
      if (current == null) ...{
        'name': _str(user['name']),
        'dept': _str(user['dept']),
        'semester': _str(user['semester']),
        'bio': _str(user['bio']),
        'slots': <Map<String, dynamic>>[],
        'sessions': 0,
      },
      'courses': courses,
      'updatedAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  // ----------------------------------------------------------------- reports
  static String _ago(Object? t) {
    if (t is! Timestamp) return 'Just now';
    final d = DateTime.now().difference(t.toDate());
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return When.short(t.toDate());
  }

  Future<List<UserReport>> fetchReports() async {
    final q = await _reports.get();
    final docs = q.docs.toList()
      ..sort((a, b) => ((b.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0)
          .compareTo((a.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
    return [
      for (final doc in docs)
        () {
          final d = doc.data();
          final against = _str(d['againstId']);
          final earlier = against.isEmpty
              ? 0
              : docs
                  .where((o) => o.id != doc.id && o.data()['againstId'] == against)
                  .length;
          return UserReport(
            id: doc.id,
            reporterId: _str(d['reporterId']),
            againstId: against,
            reason: _str(d['reason']),
            by: _str(d['reporterName']),
            against: against.isEmpty ? 'The app' : _str(d['againstName']),
            ago: _ago(d['createdAt']),
            session: _str(d['session']).isEmpty ? '—' : _str(d['session']),
            past: earlier == 0 ? 'None' : '$earlier other',
            details: _str(d['details']).isEmpty ? 'No details given.' : _str(d['details']),
            proofUrls: List<String>.from(d['proofUrls'] ?? const []),
            proofRequested: d['status'] == 'proofRequested',
            resolved: d['status'] == 'resolved',
          )..outcome = d['outcome'] as String?;
        }()
    ];
  }

  Future<void> _close(UserReport r, String outcome) => _reports.doc(r.id).update(
      {'status': 'resolved', 'outcome': outcome, 'updatedAt': Timestamp.now()});

  Future<void> dismiss(UserReport r) => _close(r, 'Dismissed');

  Future<void> requestProof(UserReport r) => _reports
      .doc(r.id)
      .update({'status': 'proofRequested', 'updatedAt': Timestamp.now()});

  /// The reported person sees the warning the next time the app syncs.
  Future<void> warn(UserReport r) async {
    await _users.doc(r.againstId).set({
      'warnings': FieldValue.arrayUnion([
        {'id': r.id, 'reason': r.reason, 'at': Timestamp.now()}
      ])
    }, SetOptions(merge: true));
    await _close(r, 'Warning sent');
  }

  Future<void> block(UserReport r) async {
    await blockUser(r.againstId, r.reason);
    await _close(r, 'Blocked');
  }

  /// Blocks the account, hides the mentor profile and cancels open sessions.
  Future<void> blockUser(String uid, String reason) async {
    await _users
        .doc(uid)
        .set({'banned': true, 'banReason': reason}, SetOptions(merge: true));
    await _mentors.doc(uid).delete();
    for (final side in const [
      ('mentorId', 'mentorCancelled'),
      ('studentId', 'studentCancelled'),
    ]) {
      final q = await db.collection('bookings').where(side.$1, isEqualTo: uid).get();
      for (final b in q.docs) {
        final s = b.data()['status'];
        if (s == 'pending' || s == 'accepted') {
          await b.reference.update({
            'status': side.$2,
            'timeProposed': false,
            'updatedAt': Timestamp.now(),
          });
        }
      }
    }
  }

  Future<void> unblockUser(String uid) async {
    await _users.doc(uid).set({'banned': false, 'banReason': ''}, SetOptions(merge: true));
    await publishMentor(uid);
  }
}
