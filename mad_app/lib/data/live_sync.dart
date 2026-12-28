import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_service.dart';
import '../mentor/mentor_data.dart';
import '../services/fcm_service.dart';
import '../services/notification_router.dart';
import 'student_data.dart';
import 'when.dart';

/// A report the signed-in user sent to the admin.
class MyReport {
  final String id, reason, against, status, outcome;
  final int proofs;
  const MyReport(this.id, this.reason, this.against, this.status, this.outcome, this.proofs);

  String get statusLabel => switch (status) {
        'resolved' => 'Reviewed',
        'proofRequested' => 'Proof needed',
        _ => 'With admin',
      };
}

/// A warning the admin sent to the signed-in user.
class AdminWarning {
  final String id, reason;
  const AdminWarning(this.id, this.reason);
}

/// Keeps [StudentStore] and [MentorStore] in step with Cloud Firestore for the
/// signed-in user. Screens keep working with the two stores; this class:
///  * fills the stores from Firestore (real mentors, bookings, chats, reviews),
///  * watches the stores and writes the user's changes back.
///
/// Collections:
///  * mentors/{uid}            public profile of an approved mentor
///  * bookings/{id}            one session request between a student and a mentor
///  * chats/{studentId_mentorId} and chats/{..}/messages/{id}
///  * reviews/{bookingId}      one review per completed session
///  * reports/{id}             complaints with screenshot links, for the admin
class LiveSync {
  LiveSync._();
  static final LiveSync I = LiveSync._();

  /// Shows a problem to the user (set in main.dart).
  static void Function(String message)? report;

  static const welcomeId = 'welcome';

  /// A sync problem the user should see (null when all is well).
  final ValueNotifier<String?> problem = ValueNotifier<String?>(null);

  /// The newest admin warning the user has not acknowledged.
  final ValueNotifier<AdminWarning?> warning = ValueNotifier<AdminWarning?>(null);

  /// Why the admin blocked this account (null when not blocked).
  final ValueNotifier<String?> banned = ValueNotifier<String?>(null);

  final ValueNotifier<List<MyReport>> myReports = ValueNotifier<List<MyReport>>([]);
  List<Map<String, dynamic>> _reportDocs = [];

  FirebaseFirestore? _db;
  AppUser? _user;
  bool _applying = false;
  bool _reported = false;

  final List<StreamSubscription<dynamic>> _subs = [];
  final List<Timer> _retries = [];
  final Set<String> _msgChats = {};
  final Map<String, bool> _failed = {}; // part -> refused by the rules
  int _run = 0;
  final List<VoidCallback> _unlisten = [];

  // Raw Firestore data.
  Map<String, Map<String, dynamic>> _mentorDocs = {};
  List<Map<String, dynamic>> _reviewDocs = [];
  Map<String, Map<String, dynamic>> _sDocs = {};
  Map<String, Map<String, dynamic>> _mDocs = {};
  final Map<String, Map<String, dynamic>> _sChats = {};
  final Map<String, Map<String, dynamic>> _mChats = {};
  List<Map<String, dynamic>> _appDocs = [];
  Map<String, dynamic> _userDoc = {};
  bool _appsLoaded = false;
  bool _userLoaded = false;
  bool _mentorDocLoaded = false;

  // Objects shown by the screens, updated in place so open screens stay current.
  final Map<String, SBooking> _sModels = {};
  final Map<String, MBooking> _mModels = {};
  final Map<String, Map<String, dynamic>> _sBase = {};
  final Map<String, Map<String, dynamic>> _mBase = {};
  final Map<String, SThread> _sThreads = {}; // by mentor uid
  final Map<String, MThread> _mThreads = {}; // by student uid
  final Map<String, int> _sUnread = {};
  final Map<String, int> _mUnread = {};
  final Set<String> _seen = {};
  final Set<String> _alerted = {};
  List<String> _blockedBase = [];
  String _published = '';
  Map<String, MCourse> _courseBase = {};

  bool get active => _user != null;
  String get uid => _user!.id;

  CollectionReference<Map<String, dynamic>> _col(String name) => _db!.collection(name);

  // ------------------------------------------------------------ start / stop
  void start(AppUser user, FirebaseFirestore db) {
    if (_user?.id == user.id && identical(_db, db)) return;
    stop();
    _db = db;
    _user = user;

    final s = StudentStore.I, m = MentorStore.I;
    s.goLive(user);
    m.goLive(user);
    s.onReview = _addReview;

    _watch(s.bookings, _pushStudentBookings);
    _watch(s.threads, _pushStudentThreads);
    _watch(s.notifications, _pushSeen);
    _watch(s.blocked, _pushBlocked);
    _watch(m.bookings, _pushMentorBookings);
    _watch(m.threads, _pushMentorThreads);
    _watch(m.notifications, _pushSeen);
    _watch(m.courses, _pushCourses);
    _watch(m.slots, () => publishMentor());
    _watch(m.approval, _rebuildMentorNotes);

    _listen('your profile', () => _col('users').doc(user.id).snapshots(), _onUser);
    _listen('mentors', () => _col('mentors').snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      _mentorDocs = {for (final d in q.docs) d.id: d.data()};
      _rebuildTutors();
    });
    _listen('your mentor profile',
        () => _col('mentors').doc(user.id).snapshots(includeMetadataChanges: true),
        _onOwnMentorDoc);
    _listen('reviews', () => _col('reviews').snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      _reviewDocs = [for (final d in q.docs) d.data()]
        ..sort((a, b) => _ms(b['createdAt']).compareTo(_ms(a['createdAt'])));
      _rebuildReviews();
      _rebuildTutors();
    });
    _listen('your requests',
        () => _col('bookings').where('studentId', isEqualTo: user.id).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      _sDocs = {for (final d in q.docs) d.id: d.data()};
      _rebuildStudentBookings();
    });
    _listen('your mentor sessions',
        () => _col('bookings').where('mentorId', isEqualTo: user.id).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      _mDocs = {for (final d in q.docs) d.id: d.data()};
      _rebuildMentorBookings();
      publishMentor();
    });
    _listen('chats', () => _col('chats').where('members', arrayContains: user.id).snapshots(),
        _onChats);
    _listen('reports',
        () => _col('reports').where('reporterId', isEqualTo: user.id).snapshots(), _onReports);
    _listen('your courses',
        () => _col('mentorApplications').where('uid', isEqualTo: user.id).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      _appDocs = [
        for (final d in q.docs) {...d.data(), 'docId': d.id}
      ]..sort((a, b) => _ms(a['createdAt']).compareTo(_ms(b['createdAt'])));
      _appsLoaded = true;
      _rebuildCourses();
    });
  }

  void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    for (final t in _retries) {
      t.cancel();
    }
    for (final f in _unlisten) {
      f();
    }
    _subs.clear();
    _retries.clear();
    _msgChats.clear();
    _failed.clear();
    _alerted.clear();
    _run++;
    _unlisten.clear();
    _mentorDocs = {};
    _reviewDocs = [];
    _sDocs = {};
    _mDocs = {};
    _sChats.clear();
    _mChats.clear();
    _appDocs = [];
    _userDoc = {};
    _appsLoaded = _userLoaded = _mentorDocLoaded = false;
    _sModels.clear();
    _mModels.clear();
    _sBase.clear();
    _mBase.clear();
    _sThreads.clear();
    _mThreads.clear();
    _sUnread.clear();
    _mUnread.clear();
    _seen.clear();
    _blockedBase = [];
    _published = '';
    _courseBase = {};
    _reported = false;
    _reportDocs = [];
    _messages.clear();
    problem.value = null;
    warning.value = null;
    banned.value = null;
    myReports.value = [];
    StudentStore.I.onReview = null;
    _user = null;
    _db = null;
  }

  void _watch(Listenable n, VoidCallback push) {
    void run() {
      if (!_applying && active) push();
    }

    n.addListener(run);
    _unlisten.add(() => n.removeListener(run));
  }

  /// Listens to [open]. A failed listener is dead in Firestore, so it is opened
  /// again after a pause; the app then recovers without being restarted.
  void _listen<T>(String part, Stream<T> Function() open, void Function(T) onData,
      [int attempt = 0]) {
    final run = _run;
    late final StreamSubscription<T> sub;
    sub = open().listen((event) {
      if (_failed.remove(part) != null) {
        attempt = 0;
        _showProblem();
      }
      onData(event);
    }, onError: (Object e) {
      sub.cancel();
      _subs.remove(sub);
      _fail(part, e);
      final wait = Duration(seconds: const [3, 6, 15, 30, 60][attempt.clamp(0, 4)]);
      late final Timer timer;
      timer = Timer(wait, () {
        _retries.remove(timer);
        if (run == _run) _listen(part, open, onData, attempt + 1);
      });
      _retries.add(timer);
    });
    _subs.add(sub);
  }

  @visibleForTesting
  void listenForTest<T>(String part, Stream<T> Function() open, void Function(T) onData) =>
      _listen(part, open, onData);

  void _showProblem() {
    if (_failed.isEmpty) {
      problem.value = null;
      _reported = false;
      return;
    }
    final parts = _failed.keys.join(', ');
    problem.value = _failed.containsValue(true)
        ? 'Firebase refused: $parts. Check that the latest firestore.rules are published. Retrying…'
        : 'Could not load: $parts. Check your internet connection. Retrying…';
  }

  void _fail(String part, Object e) {
    debugPrint('LiveSync [$part]: $e');
    _failed[part] = e is FirebaseException && e.code == 'permission-denied';
    _showProblem();
    if (!_reported) {
      _reported = true;
      report?.call(problem.value!);
    }
  }

  /// Sends a write without waiting for it (it also works offline).
  void _write(Future<void> f) {
    f.catchError((Object e) {
      debugPrint('LiveSync write: $e');
      report?.call(e is FirebaseException && e.code == 'permission-denied'
          ? 'That change was not allowed.'
          : 'Could not save your change. Try again.');
    });
  }

  /// Applies remote data to the stores without writing it straight back.
  void _apply(VoidCallback fn) {
    final before = _applying;
    _applying = true;
    try {
      fn();
    } finally {
      _applying = before;
    }
  }

  static int _ms(Object? t) => t is Timestamp ? t.millisecondsSinceEpoch : 0;
  static DateTime? _dt(Object? t) => t is Timestamp ? t.toDate() : null;
  static String _str(Object? v) => v is String ? v : '';
  static String chatId(String studentId, String mentorId) => '${studentId}_$mentorId';

  static String initials(String name) {
    final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    if (p.length == 1) return p.first[0].toUpperCase();
    return (p.first[0] + p.last[0]).toUpperCase();
  }

  // ------------------------------------------------------------- own profile
  void _onUser(DocumentSnapshot<Map<String, dynamic>> snap) {
    final d = snap.data();
    if (d == null) return;
    _userDoc = d;
    final first = !_userLoaded;
    _userLoaded = true;
    final s = StudentStore.I, m = MentorStore.I;
    _apply(() {
      _seen.addAll(List<String>.from(d['seen'] ?? const []));
      if (first) {
        _blockedBase = List<String>.from(d['blocked'] ?? const []);
        s.blocked.value = List<String>.from(_blockedBase);
        if (m.bio.isEmpty) m.bio = _str(d['bio']);
      }
      m.rejectReason = _str(d['rejectReason']).isEmpty ? m.rejectReason : _str(d['rejectReason']);
    });
    // The admin may approve or reject while the app is open.
    final next = switch (d['mentorStatus']) {
      'approved' => Approval.approved,
      'pending' => Approval.pending,
      'rejected' => Approval.rejected,
      _ => null,
    };
    if (next != null && next != m.approval.value) {
      _apply(() => m.approval.value = next);
    }
    banned.value = d['banned'] == true ? _str(d['banReason']) : null;
    _rebuildWarning();
    _rebuildCourses();
    _applyPrivateNotes();
    _rebuildStudentNotes();
    _rebuildMentorNotes();
    publishMentor();
  }

  void _applyPrivateNotes() {
    final mine = Map<String, dynamic>.from(_userDoc['notes'] ?? const {});
    for (final e in _sModels.entries) {
      final v = _str(mine[e.key]);
      if (v.isNotEmpty) {
        e.value.myNotes = v;
        _sBase[e.key]?['_mine'] = v;
      }
    }
    for (final e in _mModels.entries) {
      final v = _str(mine[e.key]);
      if (v.isNotEmpty) {
        e.value.privateNotes = v;
        _mBase[e.key]?['_mine'] = v;
      }
    }
  }

  void _pushBlocked() {
    final now = StudentStore.I.blocked.value;
    if (listEquals(now, _blockedBase)) return;
    _blockedBase = List<String>.from(now);
    _write(_col('users').doc(uid).set({'blocked': _blockedBase}, SetOptions(merge: true)));
  }

  // ----------------------------------------------------------------- reviews
  List<Map<String, dynamic>> _reviewsFor(String mentorId) =>
      _reviewDocs.where((r) => r['mentorId'] == mentorId).toList();

  static SReview _sReview(Map<String, dynamic> r) => SReview(
        initials(_str(r['studentName'])),
        _str(r['studentName']),
        (r['stars'] as num?)?.toInt() ?? 5,
        _str(r['text']),
        When.short(_dt(r['createdAt']) ?? DateTime.now()),
      );

  void _rebuildReviews() {
    _apply(() {
      MentorStore.I.reviews = [
        for (final r in _reviewsFor(uid))
          MReview(
              initials(_str(r['studentName'])),
              _str(r['studentName']),
              (r['stars'] as num?)?.toInt() ?? 5,
              _str(r['text']),
              When.short(_dt(r['createdAt']) ?? DateTime.now())),
      ];
      MentorStore.I.touchProfile();
    });
    _rebuildMentorNotes();
  }

  void _addReview(SBooking b, int stars, String text) {
    _write(_col('reviews').doc(b.id).set({
      'bookingId': b.id,
      'mentorId': b.tutor.id,
      'studentId': uid,
      'studentName': StudentStore.I.name,
      'stars': stars,
      'text': text,
      'createdAt': Timestamp.now(),
    }));
  }

  // ------------------------------------------------------------------ tutors
  STutor? _tutorFrom(String id, Map<String, dynamic> d) {
    final courses = [
      for (final c in List<Map<String, dynamic>>.from(
          (d['courses'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map))))
        SCourse(_str(c['code']), _str(c['name']), _str(c['teacher']), _str(c['grade']),
            _str(c['semester'])),
    ];
    final today = When.weekday(DateTime.now());
    final slots = [
      for (final e in (d['slots'] as List? ?? const []))
        SSlot(_str((e as Map)['day']), _str(e['from']), _str(e['to'])),
    ];
    final reviews = _reviewsFor(id);
    final total = reviews.fold<int>(0, (a, r) => a + ((r['stars'] as num?)?.toInt() ?? 0));
    final name = _str(d['name']);
    return STutor(
      id: id,
      name: name,
      initials: initials(name),
      dept: _str(d['dept']),
      semester: _str(d['semester']),
      bio: _str(d['bio']).isEmpty ? 'No bio yet.' : _str(d['bio']),
      gender: '',
      verified: true,
      rating: reviews.isEmpty ? 0 : double.parse((total / reviews.length).toStringAsFixed(1)),
      reviews: reviews.length,
      sessions: (d['sessions'] as num?)?.toInt() ?? 0,
      courses: courses,
      slots: slots,
      freeTonight: slots.any((s) => s.day == today),
      reviewList: [for (final r in reviews.take(5)) _sReview(r)],
      isDemo: false,
    );
  }

  /// Students see every approved mentor who offers at least one course.
  void _rebuildTutors() {
    final list = <STutor>[];
    for (final e in _mentorDocs.entries) {
      if (e.key == uid) continue;
      final t = _tutorFrom(e.key, e.value);
      if (t != null && t.courses.isNotEmpty) list.add(t);
    }
    _apply(() {
      StudentStore.I.tutors = list;
      StudentStore.I.touchCatalog();
    });
    _rebuildStudentBookings();
  }

  STutor _tutorForBooking(Map<String, dynamic> d) {
    final id = _str(d['mentorId']);
    final known = StudentStore.I.tutorById(id);
    if (known != null) return known;
    final doc = _mentorDocs[id];
    if (doc != null) {
      final t = _tutorFrom(id, doc)!;
      if (t.courses.isNotEmpty) return t;
    }
    final name = _str(d['mentorName']);
    return STutor(
      id: id,
      name: name,
      initials: initials(name),
      dept: '',
      semester: '',
      bio: '',
      gender: '',
      verified: true,
      rating: 0,
      reviews: 0,
      sessions: 0,
      courses: [
        SCourse(_str(d['courseCode']), _str(d['courseName']), _str(d['teacher']),
            _str(d['grade']), '')
      ],
      slots: const [],
      isDemo: false,
    );
  }

  // -------------------------------------------------------- student bookings
  static String _sStatusOut(SStatus s) => switch (s) {
        SStatus.pending => 'pending',
        SStatus.accepted => 'accepted',
        SStatus.completed => 'completed',
        SStatus.declined => 'declined',
        SStatus.cancelled => 'studentCancelled',
        SStatus.noShow => 'noShow',
      };

  static SStatus _sStatusIn(String s) => switch (s) {
        'accepted' => SStatus.accepted,
        'completed' => SStatus.completed,
        'declined' => SStatus.declined,
        'studentCancelled' || 'mentorCancelled' => SStatus.cancelled,
        'noShow' => SStatus.noShow,
        _ => SStatus.pending,
      };

  Map<String, dynamic> _sMap(SBooking b) => {
        'status': _sStatusOut(b.status),
        'cancelReason': b.cancelReason,
        'cancelledLate': b.cancelledLate,
        'timeProposed': b.timeProposed,
        'proposedBy': b.timeProposed ? b.proposedBy : '',
        'proposedDate': b.proposedDate,
        'proposedYear': b.proposedYear,
        'proposedTime': b.proposedTime,
        'reschedules': b.reschedules,
        'changeReason': b.changeReason,
        'date': b.date,
        'year': b.year,
        'time': b.time,
        'reviewed': b.reviewed,
        'acceptedOn': b.acceptedOn,
        '_mine': b.myNotes,
      };

  /// A request nobody answered within 3 days counts as expired.
  static bool _expired(Map<String, dynamic> d) {
    final made = _dt(d['createdAt']);
    return d['status'] == 'pending' &&
        made != null &&
        DateTime.now().difference(made) > const Duration(days: 3);
  }

  void _fillStudent(SBooking b, Map<String, dynamic> d) {
    b.tutor = _tutorForBooking(d);
    b.date = _str(d['date']);
    b.year = _str(d['year']);
    b.time = _str(d['time']);
    final hours = (d['hours'] as num?)?.toInt() ?? 1;
    b.length = hours == 1 ? '1 hr' : '$hours hrs';
    b.endTime = StudentStore.addHours(b.time, hours);
    b.status = _expired(d) ? SStatus.declined : _sStatusIn(_str(d['status']));
    b.link = d['link'] as String?;
    b.timeProposed = d['timeProposed'] == true;
    b.proposedBy = _str(d['proposedBy']);
    b.proposedDate = d['proposedDate'] as String?;
    b.proposedYear = d['proposedYear'] as String?;
    b.proposedTime = d['proposedTime'] as String?;
    b.reschedules = (d['reschedules'] as num?)?.toInt() ?? 0;
    b.changeReason = d['changeReason'] as String?;
    b.requested = _str(d['requested']);
    b.acceptedOn = _str(d['acceptedOn']);
    b.cancelReason = d['status'] == 'mentorCancelled'
        ? 'Cancelled by the tutor'
        : d['cancelReason'] as String?;
    b.cancelledLate = d['cancelledLate'] == true;
    b.reviewed = d['reviewed'] == true;
    b.tutorNotes = List<String>.from(d['tutorNotes'] ?? const []);
    b.noteFiles = List<String>.from(d['noteFiles'] ?? const []);
    final start = When.parse(b.date, b.year, b.time);
    final left = start?.difference(DateTime.now());
    b.today = start != null && When.sameDay(start, DateTime.now());
    b.soon = left != null && left.inMinutes <= 60 && left.inMinutes > -120;
  }

  void _rebuildStudentBookings() {
    final ids = _sDocs.keys.toList()
      ..sort((a, b) => _ms(_sDocs[b]!['createdAt']).compareTo(_ms(_sDocs[a]!['createdAt'])));
    final mine = Map<String, dynamic>.from(_userDoc['notes'] ?? const {});
    _apply(() {
      final list = <SBooking>[];
      for (final id in ids) {
        final d = _sDocs[id]!;
        final b = _sModels.putIfAbsent(
            id,
            () => SBooking(
                  id: id,
                  tutor: _tutorForBooking(d),
                  course: SCourse(_str(d['courseCode']), _str(d['courseName']),
                      _str(d['teacher']), _str(d['grade']), ''),
                  date: '',
                  time: '',
                  endTime: '',
                  status: SStatus.pending,
                  isDemo: false,
                ));
        _fillStudent(b, d);
        if (_str(mine[id]).isNotEmpty) b.myNotes = _str(mine[id]);
        _sBase[id] = _sMap(b);
        list.add(b);
      }
      StudentStore.I.bookings.value = list;
    });
    _rebuildStudentThreads();
    _rebuildStudentNotes();
  }

  void _pushStudentBookings() {
    for (final b in List<SBooking>.of(StudentStore.I.bookings.value)) {
      final base = _sBase[b.id];
      if (base == null) {
        _createBooking(b);
        continue;
      }
      final now = _sMap(b);
      final changed = _diff(base, now);
      if (changed.isEmpty) continue;
      _sBase[b.id] = now;
      final mine = changed.remove('_mine');
      if (mine != null) {
        _write(_col('users').doc(uid).set({
          'notes': {b.id: mine}
        }, SetOptions(merge: true)));
      }
      if (changed.isEmpty) continue;
      changed['updatedAt'] = Timestamp.now();
      _write(_col('bookings').doc(b.id).update(changed));
      if (changed['status'] == 'accepted') {
        _openChat(
            studentId: uid,
            mentorId: b.tutor.id,
            studentName: StudentStore.I.name,
            mentorName: b.tutor.name,
            course: b.course.name,
            bookingId: b.id);
      }
    }
  }

  void _createBooking(SBooking b) {
    _sModels[b.id] = b;
    _sBase[b.id] = _sMap(b);
    final s = StudentStore.I;
    _write(_col('bookings').doc(b.id).set({
      'studentId': uid,
      'mentorId': b.tutor.id,
      'studentName': s.name,
      'studentSemester': s.semester,
      'mentorName': b.tutor.name,
      'courseCode': b.course.code,
      'courseName': b.course.name,
      'teacher': b.course.teacher,
      'grade': b.course.grade,
      'date': b.date,
      'year': b.year,
      'time': b.time,
      'hours': b.length == '1 hr' ? 1 : 2,
      'note': b.note,
      'status': 'pending',
      'link': null,
      'timeProposed': false,
      'proposedBy': '',
      'proposedDate': null,
      'proposedYear': null,
      'proposedTime': null,
      'changeReason': null,
      'reschedules': 0,
      'reviewed': false,
      'requested': b.requested,
      'acceptedOn': '',
      'cancelReason': null,
      'cancelledLate': false,
      'tutorNotes': <String>[],
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    }));
  }

  static Map<String, dynamic> _diff(Map<String, dynamic> a, Map<String, dynamic> b) {
    final out = <String, dynamic>{};
    for (final k in b.keys) {
      final x = a[k], y = b[k];
      final same = x is List && y is List ? listEquals(x, y) : x == y;
      if (!same) out[k] = y;
    }
    return out;
  }

  // --------------------------------------------------------- mentor bookings
  static String _mStatusOut(BStatus s) => switch (s) {
        BStatus.pending => 'pending',
        BStatus.accepted => 'accepted',
        BStatus.completed => 'completed',
        BStatus.declined => 'declined',
        BStatus.studentCancelled => 'studentCancelled',
        BStatus.mentorCancelled => 'mentorCancelled',
        BStatus.noShow => 'noShow',
      };

  static BStatus _mStatusIn(String s) => switch (s) {
        'accepted' => BStatus.accepted,
        'completed' => BStatus.completed,
        'declined' => BStatus.declined,
        'studentCancelled' => BStatus.studentCancelled,
        'mentorCancelled' => BStatus.mentorCancelled,
        'noShow' => BStatus.noShow,
        _ => BStatus.pending,
      };

  Map<String, dynamic> _mMap(MBooking b) {
    final proposed = b.timeChange || b.awaitingStudent;
    return {
      'status': _mStatusOut(b.status),
      'link': b.link,
      'timeProposed': proposed,
      'proposedBy': b.timeChange ? 'student' : (b.awaitingStudent ? 'tutor' : ''),
      'proposedDate': proposed ? b.proposedDate : null,
      'proposedYear': proposed ? b.proposedYear : null,
      'proposedTime': proposed ? b.proposedTime : null,
      'date': b.date,
      'year': b.year,
      'time': b.time,
      'acceptedOn': b.acceptedOn,
      'cancelReason': b.cancelReason,
      'tutorNotes': List<String>.of(b.sharedNotes),
      'noteFiles': List<String>.of(b.noteFiles),
      '_mine': b.privateNotes,
    };
  }

  void _fillMentor(MBooking b, Map<String, dynamic> d) {
    b.date = _str(d['date']);
    b.year = _str(d['year']);
    b.time = _str(d['time']);
    final hours = (d['hours'] as num?)?.toInt() ?? 1;
    b.slot = '${b.time} – ${StudentStore.addHours(b.time, hours)}';
    b.status = _expired(d) ? BStatus.declined : _mStatusIn(_str(d['status']));
    b.link = d['link'] as String?;
    final proposed = d['timeProposed'] == true;
    b.timeChange = proposed && d['proposedBy'] == 'student';
    b.awaitingStudent = proposed && d['proposedBy'] == 'tutor';
    b.proposedDate = d['proposedDate'] as String?;
    b.proposedYear = d['proposedYear'] as String?;
    b.proposedTime = d['proposedTime'] as String?;
    b.changeReason = d['changeReason'] as String?;
    b.requested = _str(d['requested']);
    b.acceptedOn = _str(d['acceptedOn']);
    b.cancelReason = d['cancelReason'] as String?;
    b.sharedNotes = List<String>.from(d['tutorNotes'] ?? const []);
    b.noteFiles = List<String>.from(d['noteFiles'] ?? const []);
  }

  void _rebuildMentorBookings() {
    final ids = _mDocs.keys.toList()
      ..sort((a, b) => _ms(_mDocs[b]!['createdAt']).compareTo(_ms(_mDocs[a]!['createdAt'])));
    final mine = Map<String, dynamic>.from(_userDoc['notes'] ?? const {});
    _apply(() {
      final list = <MBooking>[];
      for (final id in ids) {
        final d = _mDocs[id]!;
        final hours = (d['hours'] as num?)?.toInt() ?? 1;
        final b = _mModels.putIfAbsent(
            id,
            () => MBooking(
                  id: id,
                  course: _str(d['courseName']),
                  student: _str(d['studentName']),
                  studentId: _str(d['studentId']),
                  initials: initials(_str(d['studentName'])),
                  semester: _str(d['studentSemester']),
                  length: hours == 1 ? '1 hr' : '$hours hrs',
                  note: _str(d['note']),
                  date: '',
                  time: '',
                  status: BStatus.pending,
                  isDemo: false,
                ));
        _fillMentor(b, d);
        if (_str(mine[id]).isNotEmpty) b.privateNotes = _str(mine[id]);
        _mBase[id] = _mMap(b);
        list.add(b);
      }
      MentorStore.I.bookings.value = list;
    });
    _rebuildMentorThreads();
    _rebuildMentorNotes();
  }

  void _pushMentorBookings() {
    for (final b in List<MBooking>.of(MentorStore.I.bookings.value)) {
      final base = _mBase[b.id];
      if (base == null) continue; // mentors never create bookings
      final now = _mMap(b);
      final changed = _diff(base, now);
      if (changed.isEmpty) continue;
      _mBase[b.id] = now;
      final mine = changed.remove('_mine');
      if (mine != null) {
        _write(_col('users').doc(uid).set({
          'notes': {b.id: mine}
        }, SetOptions(merge: true)));
      }
      if (changed.isEmpty) continue;
      changed['updatedAt'] = Timestamp.now();
      _write(_col('bookings').doc(b.id).update(changed));
      if (changed['status'] == 'accepted') {
        _openChat(
            studentId: b.studentId,
            mentorId: uid,
            studentName: b.student,
            mentorName: MentorStore.I.name,
            course: b.course,
            bookingId: b.id,
            message: 'Hi ${b.student.split(' ').first}, your request is accepted.');
      }
    }
  }

  // ------------------------------------------------------------------- chats
  void _openChat({
    required String studentId,
    required String mentorId,
    required String studentName,
    required String mentorName,
    required String course,
    required String bookingId,
    String? message,
  }) {
    final id = chatId(studentId, mentorId);
    final other = uid == studentId ? mentorId : studentId;
    final ref = _col('chats').doc(id);
    _write(ref.set({
      'members': [studentId, mentorId],
      'studentId': studentId,
      'mentorId': mentorId,
      'studentName': studentName,
      'mentorName': mentorName,
      'course': course,
      'bookingId': bookingId,
      'lastText': message ?? 'Request accepted',
      'lastAt': Timestamp.now(),
      if (message != null) 'unread': {other: FieldValue.increment(1)},
    }, SetOptions(merge: true)));
    if (message != null) {
      _write(ref.collection('messages').doc().set({
        'senderId': uid,
        'text': message,
        'at': Timestamp.now(),
      }));
    }
  }

  void _onChats(QuerySnapshot<Map<String, dynamic>> q) {
    _sChats.clear();
    _mChats.clear();
    for (final doc in q.docs) {
      final d = doc.data();
      if (d['studentId'] == uid) _sChats[_str(d['mentorId'])] = d;
      if (d['mentorId'] == uid) _mChats[_str(d['studentId'])] = d;
      if (_msgChats.add(doc.id)) {
        _listen('messages', () => doc.reference.collection('messages').orderBy('at').snapshots(),
            (QuerySnapshot<Map<String, dynamic>> m) => _onMessages(doc.id, m));
      }
    }
    _rebuildStudentThreads();
    _rebuildMentorThreads();
  }

  final Map<String, List<_ChatMsgDoc>> _messages = {};

  void _onMessages(String chat, QuerySnapshot<Map<String, dynamic>> q) {
    _messages[chat] = [
      for (final d in q.docs)
        _ChatMsgDoc(
          id: d.id,
          senderId: _str(d.data()['senderId']),
          text: _str(d.data()['text']),
          attachmentUrl: d.data()['attachmentUrl'] as String?,
          attachmentType: d.data()['attachmentType'] as String?,
          attachmentName: d.data()['attachmentName'] as String?,
          attachmentSize: (d.data()['attachmentSize'] as num?)?.toInt(),
        ),
    ];
    _rebuildStudentThreads();
    _rebuildMentorThreads();
  }

  /// Pops a notification for a new incoming chat message (once per message).
  void _alertChat(String role, String other, String name, String last, int unread,
      Object? at, bool muted) {
    if (unread <= 0 || muted) return;
    final key = 'chat:$role:$other:${_ms(at)}';
    if (!_alerted.add(key)) return;
    FcmService.instance.showLocalNotification(
      title: name.isEmpty ? 'New message' : name,
      body: last.isEmpty ? 'Sent you a message' : last,
      data: {'role': role, 'type': 'chat'},
    );
  }

  static int _unreadOf(Map<String, dynamic> chat, String who) =>
      ((chat['unread'] as Map?)?[who] as num?)?.toInt() ?? 0;

  void _rebuildStudentThreads() {
    final bookings = StudentStore.I.bookings.value;
    _apply(() {
      for (final e in _sChats.entries) {
        final other = e.key, d = e.value;
        final id = chatId(uid, other);
        final name = _str(d['mentorName']);
        final t = _sThreads.putIfAbsent(
            other,
            () => SThread(
                tutorId: other,
                name: name,
                initials: initials(name),
                course: '',
                session: '',
                shortSession: '',
                last: '',
                time: '',
                messages: []));
        final open = bookings.where((b) => b.tutor.id == other && b.status == SStatus.accepted);
        final b = open.isEmpty ? null : open.first;
        t.course = b?.course.name ?? _str(d['course']);
        t.session = b == null ? '' : '${b.date} · ${b.time}';
        t.shortSession = b?.date ?? '';
        // The chat stays open after the session ends.
        t.readOnly = false;
        t.sessionDone = b == null;
        t.last = _str(d['lastText']);
        t.time = When.chat(_dt(d['lastAt']));
        t.unread = _unreadOf(d, uid);
        t.seenByOther = _unreadOf(d, other) == 0;
        _sUnread[other] = t.unread;
        _alertChat('student', other, name, t.last, t.unread, d['lastAt'], t.muted);
        final msgs = _messages[id];
        if (msgs != null) {
          t.messages
            ..clear()
            ..addAll([
              for (final m in msgs)
                SMsg(
                  m.text,
                  m.senderId == uid,
                  id: m.id,
                  attachmentUrl: m.attachmentUrl,
                  attachmentType: m.attachmentType,
                  attachmentName: m.attachmentName,
                  attachmentSize: m.attachmentSize,
                ),
            ]);
        }
      }
      final list = _sThreads.values.toList()
        ..sort((a, b) => _ms(_sChats[b.tutorId]?['lastAt'])
            .compareTo(_ms(_sChats[a.tutorId]?['lastAt'])));
      StudentStore.I.threads.value = list;
    });
  }

  void _rebuildMentorThreads() {
    final bookings = MentorStore.I.bookings.value;
    _apply(() {
      for (final e in _mChats.entries) {
        final other = e.key, d = e.value;
        final id = chatId(other, uid);
        final name = _str(d['studentName']);
        final t = _mThreads.putIfAbsent(
            other,
            () => MThread(
                otherId: other,
                name: name,
                initials: initials(name),
                course: '',
                session: '',
                shortSession: '',
                last: '',
                time: '',
                messages: []));
        final open = bookings.where((b) => b.studentId == other && b.status == BStatus.accepted);
        final b = open.isEmpty ? null : open.first;
        t.course = b?.course ?? _str(d['course']);
        t.session = b == null ? '' : '${b.date} · ${b.time}';
        t.shortSession = b?.date ?? '';
        // The chat stays open after the session ends.
        t.readOnly = false;
        t.sessionDone = b == null;
        t.last = _str(d['lastText']);
        t.time = When.chat(_dt(d['lastAt']));
        t.unread = _unreadOf(d, uid);
        t.seenByOther = _unreadOf(d, other) == 0;
        _mUnread[other] = t.unread;
        _alertChat('mentor', other, name, t.last, t.unread, d['lastAt'], false);
        final msgs = _messages[id];
        if (msgs != null) {
          t.messages
            ..clear()
            ..addAll([
              for (final m in msgs)
                MMessage(
                  m.text,
                  m.senderId == uid,
                  id: m.id,
                  attachmentUrl: m.attachmentUrl,
                  attachmentType: m.attachmentType,
                  attachmentName: m.attachmentName,
                  attachmentSize: m.attachmentSize,
                ),
            ]);
        }
      }
      final list = _mThreads.values.toList()
        ..sort((a, b) => _ms(_mChats[b.otherId]?['lastAt'])
            .compareTo(_ms(_mChats[a.otherId]?['lastAt'])));
      MentorStore.I.threads.value = list;
    });
  }

  void _pushStudentThreads() {
    for (final t in List<SThread>.of(StudentStore.I.threads.value)) {
      _sThreads.putIfAbsent(t.tutorId, () => t);
      final open = StudentStore.I.bookings.value.where((b) =>
          b.tutor.id == t.tutorId &&
          (b.status == SStatus.accepted || b.status == SStatus.completed));
      for (var i = 0; i < t.messages.length; i++) {
        final m = t.messages[i];
        if (m.id != null || open.isEmpty) continue;
        final id = chatId(uid, t.tutorId);
        final ref = _col('chats').doc(id).collection('messages').doc();
        t.messages[i] = SMsg(
          m.text,
          true,
          id: ref.id,
          attachmentUrl: m.attachmentUrl,
          attachmentType: m.attachmentType,
          attachmentName: m.attachmentName,
          attachmentSize: m.attachmentSize,
        );
        _sendMessage(
            ref: ref,
            exists: _sChats.containsKey(t.tutorId),
            studentId: uid,
            mentorId: t.tutorId,
            studentName: StudentStore.I.name,
            mentorName: t.name,
            course: open.first.course.name,
            bookingId: open.first.id,
            text: m.text,
            attachmentUrl: m.attachmentUrl,
            attachmentType: m.attachmentType,
            attachmentName: m.attachmentName,
            attachmentSize: m.attachmentSize);
      }
      _markRead(_sUnread, t.tutorId, t.unread, chatId(uid, t.tutorId));
    }
  }

  void _pushMentorThreads() {
    for (final t in List<MThread>.of(MentorStore.I.threads.value)) {
      if (t.otherId.isEmpty) continue;
      _mThreads.putIfAbsent(t.otherId, () => t);
      final open = MentorStore.I.bookings.value.where((b) =>
          b.studentId == t.otherId &&
          (b.status == BStatus.accepted || b.status == BStatus.completed));
      for (var i = 0; i < t.messages.length; i++) {
        final m = t.messages[i];
        if (m.id != null || open.isEmpty) continue;
        final id = chatId(t.otherId, uid);
        final ref = _col('chats').doc(id).collection('messages').doc();
        t.messages[i] = MMessage(
          m.text,
          true,
          id: ref.id,
          attachmentUrl: m.attachmentUrl,
          attachmentType: m.attachmentType,
          attachmentName: m.attachmentName,
          attachmentSize: m.attachmentSize,
        );
        _sendMessage(
            ref: ref,
            exists: _mChats.containsKey(t.otherId),
            studentId: t.otherId,
            mentorId: uid,
            studentName: t.name,
            mentorName: MentorStore.I.name,
            course: open.first.course,
            bookingId: open.first.id,
            text: m.text,
            attachmentUrl: m.attachmentUrl,
            attachmentType: m.attachmentType,
            attachmentName: m.attachmentName,
            attachmentSize: m.attachmentSize);
      }
      _markRead(_mUnread, t.otherId, t.unread, chatId(t.otherId, uid));
    }
  }

  void _sendMessage({
    required DocumentReference<Map<String, dynamic>> ref,
    required bool exists,
    required String studentId,
    required String mentorId,
    required String studentName,
    required String mentorName,
    required String course,
    required String bookingId,
    required String text,
    String? attachmentUrl,
    String? attachmentType,
    String? attachmentName,
    int? attachmentSize,
  }) {
    final other = uid == studentId ? mentorId : studentId;
    final preview = text.isNotEmpty
        ? text
        : switch (attachmentType) {
            'image' => 'Photo',
            'video' => 'Video',
            'pdf' => (attachmentName ?? '').isNotEmpty ? attachmentName! : 'PDF document',
            _ => 'Attachment',
          };
    _write(_col('chats').doc(chatId(studentId, mentorId)).set({
      if (!exists) ...{
        'members': [studentId, mentorId],
        'studentId': studentId,
        'mentorId': mentorId,
        'studentName': studentName,
        'mentorName': mentorName,
        'course': course,
        'bookingId': bookingId,
      },
      'lastText': preview,
      'lastAt': Timestamp.now(),
      'unread': {other: FieldValue.increment(1)},
    }, SetOptions(merge: true)));
    _write(ref.set({
      'senderId': uid,
      'text': text,
      'at': Timestamp.now(),
      'attachmentUrl': ?attachmentUrl,
      'attachmentType': ?attachmentType,
      'attachmentName': ?attachmentName,
      'attachmentSize': ?attachmentSize,
    }));
  }

  void _markRead(Map<String, int> base, String other, int unread, String chat) {
    if (unread != 0 || (base[other] ?? 0) == 0) return;
    base[other] = 0;
    _write(_col('chats').doc(chat).set({
      'unread': {uid: 0}
    }, SetOptions(merge: true)));
  }

  // ---------------------------------------------------------- mentor profile
  void _onOwnMentorDoc(DocumentSnapshot<Map<String, dynamic>> snap) {
    final d = snap.data();
    // "Missing" in the offline cache does not mean missing on the server.
    if (d == null && snap.metadata.isFromCache) return;
    final m = MentorStore.I;
    if (d != null) {
      _apply(() {
        m.slots.value = [
          for (final e in (d['slots'] as List? ?? const []))
            MSlot(_str((e as Map)['day']), _str(e['from']), _str(e['to'])),
        ];
        if (!_mentorDocLoaded) {
          if (_str(d['name']).isNotEmpty) m.name = _str(d['name']);
          if (_str(d['dept']).isNotEmpty) m.department = _str(d['dept']);
          if (_str(d['semester']).isNotEmpty) m.semester = _str(d['semester']);
          m.bio = _str(d['bio']);
        }
        m.touchProfile();
      });
    }
    final first = !_mentorDocLoaded;
    _mentorDocLoaded = true;
    if (first) publishMentor();
  }

  /// Mentor courses come from the applications the admin reviewed, plus the
  /// mentor's own edits (rename, switch off, delete).
  void _rebuildCourses() {
    if (!_appsLoaded) return;
    final edits = Map<String, dynamic>.from(_userDoc['courseEdits'] ?? const {});
    final byCode = <String, MCourse>{};
    Map<String, dynamic>? rejected;
    for (final a in _appDocs) {
      final status = _str(a['status']);
      if (status == 'rejected') {
        rejected = a;
        continue;
      }
      final id = _str(a['docId']);
      final e = Map<String, dynamic>.from(edits[id] ?? const {});
      if (e['deleted'] == true) continue;
      final code = _str(e['code']).isEmpty ? _str(a['code']) : _str(e['code']);
      final course = MCourse(
        code,
        _str(e['name']).isEmpty ? _str(a['courseName']) : _str(e['name']),
        teacher: e['teacher'] is String ? _str(e['teacher']) : _str(a['teacher']),
        semester: _str(a['courseSemester']).isEmpty
            ? _str(a['semester'])
            : _str(a['courseSemester']),
        grade: _str(a['grade']),
        active: e['active'] != false,
        inReview: status != 'approved',
        appId: id,
      );
      final old = byCode[code];
      if (old == null || old.inReview || !course.inReview) byCode[code] = course;
    }
    _apply(() {
      final m = MentorStore.I;
      _courseBase = {for (final c in byCode.values) c.appId: c.copy()};
      m.rejected = rejected == null
          ? null
          : MCourse(_str(rejected['code']), _str(rejected['courseName']),
              grade: _str(rejected['grade']),
              teacher: When.short(_dt(rejected['createdAt']) ?? DateTime.now()));
      m.courses.value = byCode.values.toList();
    });
    _rebuildMentorNotes();
    publishMentor();
  }

  void _pushCourses() {
    final now = {
      for (final c in MentorStore.I.courses.value)
        if (c.appId.isNotEmpty) c.appId: c
    };
    final edits = <String, dynamic>{};
    for (final e in _courseBase.entries) {
      final c = now[e.key];
      if (c == null) {
        edits[e.key] = {'deleted': true};
      } else if (!c.sameAs(e.value)) {
        edits[e.key] = {
          'code': c.code,
          'name': c.name,
          'teacher': c.teacher,
          'active': c.active,
        };
      }
    }
    if (edits.isNotEmpty) {
      _courseBase = {for (final c in now.values) c.appId: c.copy()};
      _write(_col('users').doc(uid).set({'courseEdits': edits}, SetOptions(merge: true)));
    }
    publishMentor();
  }

  /// Writes the public mentor profile that students search.
  void publishMentor() {
    if (!active || !_mentorDocLoaded || !_appsLoaded || !_userLoaded) return;
    final m = MentorStore.I;
    if (m.approval.value != Approval.approved || _userDoc['mentorStatus'] != 'approved') {
      return;
    }
    final data = <String, dynamic>{
      'name': m.name,
      'dept': m.department,
      'semester': m.semester,
      'bio': m.bio,
      'courses': [
        for (final c in m.courses.value)
          if (c.active && !c.inReview)
            {
              'code': c.code,
              'name': c.name,
              'teacher': c.teacher,
              'grade': c.grade,
              'semester': c.semester,
            }
      ],
      'slots': [
        for (final s in m.slots.value) {'day': s.day, 'from': s.from, 'to': s.to}
      ],
      'sessions': m.bookings.value.where((b) => b.status == BStatus.completed).length,
    };
    final key = data.toString();
    if (key == _published) return;
    _published = key;
    _write(_col('mentors').doc(uid).set({...data, 'updatedAt': Timestamp.now()}));
  }

  /// Call after the mentor (or student) edits name, department, semester or bio.
  void saveProfile() {
    if (!active) return;
    final m = MentorStore.I;
    _write(_col('users').doc(uid).set(
        {'name': m.name, 'dept': m.department, 'semester': m.semester, 'bio': m.bio},
        SetOptions(merge: true)));
    publishMentor();
  }

  // ----------------------------------------------------- reports and warnings
  void _onReports(QuerySnapshot<Map<String, dynamic>> q) {
    _reportDocs = [
      for (final d in q.docs) {...d.data(), 'docId': d.id}
    ]..sort((a, b) => _ms(b['createdAt']).compareTo(_ms(a['createdAt'])));
    myReports.value = [
      for (final d in _reportDocs)
        MyReport(
            _str(d['docId']),
            _str(d['reason']),
            _str(d['againstName']).isEmpty ? 'The app' : _str(d['againstName']),
            _str(d['status']),
            _str(d['outcome']),
            (d['proofUrls'] as List? ?? const []).length),
    ];
    _rebuildStudentNotes();
    _rebuildMentorNotes();
  }

  void submitReport({
    required String againstId,
    required String againstName,
    required String reason,
    required String details,
    String session = '',
    List<String> proofUrls = const [],
  }) {
    if (!active) return;
    _write(_col('reports').doc().set({
      'reporterId': uid,
      'reporterName': StudentStore.I.name,
      'againstId': againstId,
      'againstName': againstName,
      'reason': reason,
      'details': details,
      'session': session,
      'proofUrls': proofUrls,
      'status': 'open',
      'outcome': '',
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    }));
  }

  void addProof(String reportId, String url) {
    if (!active) return;
    _write(_col('reports').doc(reportId).update({
      'proofUrls': FieldValue.arrayUnion([url]),
      'status': 'open',
      'updatedAt': Timestamp.now(),
    }));
  }

  List<Map<String, dynamic>> get _warnings => [
        for (final w in (_userDoc['warnings'] as List? ?? const []))
          Map<String, dynamic>.from(w as Map)
      ];

  void _rebuildWarning() {
    final open = _warnings.where((w) => !_seen.contains('warn:${w['id']}'));
    warning.value = open.isEmpty
        ? null
        : AdminWarning(_str(open.last['id']), _str(open.last['reason']));
  }

  void acknowledgeWarning() {
    final w = warning.value;
    if (w == null || !active) return;
    final ids = [for (final x in _warnings) 'warn:${x['id']}'];
    _seen.addAll(ids);
    warning.value = null;
    _write(_col('users')
        .doc(uid)
        .set({'seen': FieldValue.arrayUnion(ids)}, SetOptions(merge: true)));
  }

  /// (id, time, title, text) of admin related notifications.
  List<(String, Object?, String, String)> get _adminNotes => [
        for (final w in _warnings)
          ('warning:${w['id']}', w['at'], 'Warning from the PrePeer admin', _str(w['reason'])),
        for (final r in _reportDocs)
          if (r['status'] == 'proofRequested')
            ('report:${r['docId']}:proof-${_ms(r['updatedAt'])}', r['updatedAt'],
                'The admin asked for proof', 'Settings > My reports > Add screenshot')
          else if (r['status'] == 'resolved')
            ('report:${r['docId']}:done', r['updatedAt'], 'Your report was reviewed',
                'Outcome: ${_str(r['outcome'])}'),
      ];

  // ----------------------------------------------------------- notifications
  static (String, String) _noteTime(DateTime? at) {
    final t = at ?? DateTime.now();
    return (When.chat(t), When.sameDay(t, DateTime.now()) ? 'Today' : 'Earlier');
  }

  void _rebuildStudentNotes() {
    if (!active) return;
    final out = <(int, SNote)>[];
    for (final b in StudentStore.I.bookings.value) {
      final d = _sDocs[b.id];
      if (d == null) continue;
      final at = d['updatedAt'];
      final (time, group) = _noteTime(_dt(at));
      final line = '${b.course.name} · ${b.date} · ${b.time}';
      void add(String kind, String title, String sub) {
        final id = '${b.id}:$kind';
        out.add((_ms(at), SNote(title, sub, time, group, !_seen.contains(id), id: id)));
      }

      if (b.timeProposed && b.proposedBy == 'tutor') {
        add('time-${b.proposedDate}-${b.proposedTime}', '${b.tutor.name} suggested a new time',
            '${b.date} moved to ${b.proposedDate} · ${b.proposedTime}');
      } else if (d['status'] == 'accepted') {
        add('accepted', '${b.tutor.name} accepted your request', line);
        if (b.today) add('today', 'Session today', line);
      } else if (d['status'] == 'declined') {
        add('declined', '${b.tutor.name} declined your request', line);
      } else if (d['status'] == 'mentorCancelled') {
        add('cancelled', '${b.tutor.name} cancelled your session', line);
      } else if (d['status'] == 'completed' && !b.reviewed) {
        add('review', 'Write a review for ${b.tutor.name}',
            'Your ${b.course.name} session is complete');
      }
    }
    for (final n in _adminNotes) {
      final (time, group) = _noteTime(_dt(n.$2));
      out.add((_ms(n.$2), SNote(n.$3, n.$4, time, group, !_seen.contains(n.$1), id: n.$1)));
    }
    out.sort((a, b) => b.$1.compareTo(a.$1));
    for (final e in out) {
      final n = e.$2;
      if (n.unread && n.id.isNotEmpty && _alerted.add(n.id)) {
        FcmService.instance.showLocalNotification(
          title: n.title,
          body: n.sub,
          data: {'role': 'student', 'type': NotificationRouter.typeForId(n.id)},
        );
      }
    }
    _apply(() => StudentStore.I.notifications.value = [
          for (final e in out) e.$2,
          SNote('Welcome to PrePeer', 'Find a tutor and send your first request', '', 'Earlier',
              !_seen.contains(welcomeId),
              id: welcomeId),
        ]);
  }

  void _rebuildMentorNotes() {
    if (!active) return;
    final m = MentorStore.I;
    final out = <(int, MNotification)>[];
    void add(String id, Object? at, String title, String sub) {
      final (time, group) = _noteTime(_dt(at));
      out.add((_ms(at), MNotification(title, sub, time, group, !_seen.contains(id), id: id)));
    }

    for (final b in m.bookings.value) {
      final d = _mDocs[b.id];
      if (d == null) continue;
      final line = '${b.course} · ${b.date} · ${b.time}';
      if (b.timeChange) {
        add('m:${b.id}:time-${b.proposedDate}-${b.proposedTime}', d['updatedAt'],
            '${b.student} proposed a new time', '${b.date} moved to ${b.proposedDate}');
      } else if (b.status == BStatus.pending) {
        add('m:${b.id}:new', d['createdAt'], 'New request from ${b.student}', line);
      } else if (b.status == BStatus.studentCancelled) {
        add('m:${b.id}:cancelled', d['updatedAt'], '${b.student} cancelled', line);
      } else if (b.status == BStatus.noShow) {
        add('m:${b.id}:noshow', d['updatedAt'], '${b.student} reported a missed session', line);
      }
    }
    for (final r in _reviewsFor(uid)) {
      add('m:review:${r['bookingId']}', r['createdAt'], '${r['studentName']} left you a review',
          '${r['stars']} stars');
    }
    for (final n in _adminNotes) {
      add('m:${n.$1}', n.$2, n.$3, n.$4);
    }
    out.sort((a, b) => b.$1.compareTo(a.$1));
    for (final e in out) {
      final n = e.$2;
      if (n.unread && n.id.isNotEmpty && _alerted.add(n.id)) {
        FcmService.instance.showLocalNotification(
          title: n.title,
          body: n.sub,
          data: {'role': 'mentor', 'type': NotificationRouter.typeForId(n.id)},
        );
      }
    }
    _apply(() => m.notifications.value = [
          for (final e in out) e.$2,
          if (m.approval.value == Approval.approved)
            MNotification('Your mentor application was approved',
                'Add your availability so students can book you', '', 'Earlier',
                !_seen.contains('m:$welcomeId'),
                id: 'm:$welcomeId'),
        ]);
  }

  void _pushSeen() {
    final read = <String>[
      for (final n in StudentStore.I.notifications.value)
        if (!n.unread && n.id.isNotEmpty && !_seen.contains(n.id)) n.id,
      for (final n in MentorStore.I.notifications.value)
        if (!n.unread && n.id.isNotEmpty && !_seen.contains(n.id)) n.id,
    ];
    if (read.isEmpty) return;
    _seen.addAll(read);
    _write(_col('users')
        .doc(uid)
        .set({'seen': FieldValue.arrayUnion(read)}, SetOptions(merge: true)));
  }
}

class _ChatMsgDoc {
  final String id;
  final String senderId;
  final String text;
  final String? attachmentUrl;
  final String? attachmentType;
  final String? attachmentName;
  final int? attachmentSize;

  const _ChatMsgDoc({
    required this.id,
    required this.senderId,
    required this.text,
    this.attachmentUrl,
    this.attachmentType,
    this.attachmentName,
    this.attachmentSize,
  });
}
