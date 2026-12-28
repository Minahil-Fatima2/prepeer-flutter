import 'package:flutter/foundation.dart';

import '../auth/auth_service.dart';
import '../shared/chat_attachment.dart';
import '../utils/university_programs.dart';

enum SStatus { pending, accepted, completed, declined, cancelled, noShow }

class SCourse {
  final String code, name, teacher, grade, semester;
  const SCourse(this.code, this.name, this.teacher, this.grade, this.semester);
}

class SSlot {
  final String day, from, to;
  final bool booked;
  const SSlot(this.day, this.from, this.to, {this.booked = false});

  /// "4:00 – 6:00 PM" or "11:00 AM – 1:00 PM"
  String get short {
    final fa = from.split(' ').last, ta = to.split(' ').last;
    return fa == ta ? '${from.split(' ').first} – $to' : '$from – $to';
  }
}

class SReview {
  final String initials, name, text, date;
  final int stars;
  const SReview(this.initials, this.name, this.stars, this.text, this.date);
}

class STutor {
  final String id, name, initials, dept, semester, bio, gender;
  final bool verified, freeTonight;
  final double rating;
  final int reviews, sessions;
  final List<SCourse> courses;
  final List<SSlot> slots;
  final List<SReview> reviewList;
  final bool isDemo;
  const STutor({
    required this.id,
    required this.name,
    required this.initials,
    required this.dept,
    required this.semester,
    required this.bio,
    required this.gender,
    required this.verified,
    required this.rating,
    required this.reviews,
    required this.sessions,
    required this.courses,
    required this.slots,
    this.freeTonight = false,
    this.reviewList = const [],
    this.isDemo = true,
  });

  /// "★ 4.9", or "New tutor" before the first review.
  String get stars => !isDemo && reviews == 0 ? 'New tutor' : '★ $rating';
}

class SOffer {
  final STutor tutor;
  final SCourse course;
  const SOffer(this.tutor, this.course);
}

class SCourseInfo {
  final String code, name, teacher;
  final double rating;
  final int tutors;
  const SCourseInfo(this.code, this.name, this.teacher, this.rating, this.tutors);
}

class SFilters {
  String? dept;
  int? semester;
  double minRating;
  String? day;
  bool tonight;
  bool verifiedOnly;
  SFilters({
    this.dept,
    this.semester,
    this.minRating = 0,
    this.day,
    this.tonight = false,
    this.verifiedOnly = false,
  });

  SFilters copy() => SFilters(
    dept: dept,
    semester: semester,
    minRating: minRating,
    day: day,
    tonight: tonight,
    verifiedOnly: verifiedOnly,
  );

  bool get active =>
      dept != null ||
          semester != null ||
          minRating > 0 ||
          day != null ||
          tonight ||
          verifiedOnly;
}

class SBooking {
  final String id;
  STutor tutor;
  final SCourse course;
  String date; // "Mon, 16 Nov"
  String year;
  String time; // "4:00 PM"
  String endTime;
  String length;
  String note;
  SStatus status;
  String? link;
  bool today;
  bool soon; // starts within 1 hour
  bool timeProposed;
  String? proposedDate;
  String? proposedTime;
  String? proposedYear;
  String? changeReason;
  String proposedBy; // 'tutor' | 'student'
  int reschedules;
  String requested;
  String acceptedOn;
  String? cancelReason;
  bool cancelledLate;
  bool reviewed;
  List<String> tutorNotes;
  String? file;

  /// Files the tutor attached to the session notes (JSON strings).
  List<String> noteFiles = const [];
  String myNotes;
  final bool isDemo;

  SBooking({
    required this.id,
    required this.tutor,
    required this.course,
    required this.date,
    required this.time,
    required this.endTime,
    required this.status,
    this.year = '2026',
    this.length = '1 hr',
    this.note = '',
    this.link,
    this.today = false,
    this.soon = false,
    this.timeProposed = false,
    this.proposedDate,
    this.proposedTime,
    this.proposedBy = 'tutor',
    this.reschedules = 0,
    this.isDemo = true,
    this.requested = 'Mon, 16 Nov',
    this.acceptedOn = '',
    this.cancelReason,
    this.cancelledLate = false,
    this.reviewed = false,
    this.tutorNotes = const [],
    this.file,
    this.myNotes = '',
  });

  String get whenLine => today ? 'Today · $time' : '$date · $time';
  String get tutorLine => '${tutor.name} · $whenLine';
}

class SMsg {
  final String text;
  final bool mine;

  /// Firestore id; null until the message has been sent.
  final String? id;
  final String? attachmentUrl;
  final String? attachmentType; // 'image', 'video', or 'pdf'
  final String? attachmentName;
  final int? attachmentSize;

  const SMsg(
    this.text,
    this.mine, {
    this.id,
    this.attachmentUrl,
    this.attachmentType,
    this.attachmentName,
    this.attachmentSize,
  });

  bool get hasAttachment => attachmentUrl != null && attachmentUrl!.isNotEmpty;
}

class SThread {
  final String tutorId, name, initials;
  String course, session, shortSession;
  String last, time;
  int unread;
  bool readOnly;

  /// True once the booked session is over (the chat itself stays open).
  bool sessionDone = false;
  bool muted;
  bool seenByOther = true;
  final List<SMsg> messages;
  SThread({
    required this.tutorId,
    required this.name,
    required this.initials,
    required this.course,
    required this.session,
    required this.shortSession,
    required this.last,
    required this.time,
    this.unread = 0,
    this.readOnly = false,
    this.muted = false,
    required List<SMsg> messages,
  }) : messages = List<SMsg>.of(messages);
}

class SNote {
  final String title, sub, time, group;
  bool unread;
  final String id;
  SNote(this.title, this.sub, this.time, this.group, this.unread, {this.id = ''});
}

/// Data for Student mode. It starts with sample data (used by the gallery and
/// tests). For a signed-in account [goLive] empties it and LiveSync fills it
/// from Firestore.
class StudentStore {
  StudentStore._();
  static final StudentStore I = StudentStore._();

  String name = 'Ahmad Ali';
  String email = '';
  String dept = 'Computer Science';
  String semester = '4';

  void load(AppUser u) {
    name = u.name;
    email = u.email;
    dept = u.dept.isEmpty ? UniversityPrograms.defaultProgram : u.dept;
    semester = u.semester.isEmpty ? '4' : u.semester;
  }

  static List<String> get departments => UniversityPrograms.all;

  /// True once a real account is signed in.
  bool live = false;
  String get firstName => name.trim().split(' ').first;

  /// Set by LiveSync to save a review.
  void Function(SBooking booking, int stars, String text)? onReview;

  /// Changes whenever the list of tutors changes.
  final ValueNotifier<int> catalog = ValueNotifier<int>(0);
  void touchCatalog() => catalog.value++;

  /// Removes every sample record before a real account's data arrives.
  void goLive(AppUser u) {
    live = true;
    load(u);
    tutors = [];
    bookings.value = [];
    threads.value = [];
    notifications.value = [];
    blocked.value = [];
    touchCatalog();
  }

  // ---------------------------------------------------------------- data
  List<STutor> tutors = _seedTutors();
  late final ValueNotifier<List<SBooking>> bookings =
  ValueNotifier<List<SBooking>>(_seedBookings(_seedTutors()));
  final ValueNotifier<List<SThread>> threads =
  ValueNotifier<List<SThread>>(_seedThreads());
  final ValueNotifier<List<SNote>> notifications =
  ValueNotifier<List<SNote>>(_seedNotes());
  final ValueNotifier<List<String>> blocked = ValueNotifier<List<String>>([]);
  // Booking updates, Messages, Session reminders, Tips and news
  final ValueNotifier<List<bool>> notifSettings =
  ValueNotifier<List<bool>>([true, true, true, false]);

  STutor? tutorById(String id) {
    for (final t in tutors) {
      if (t.id == id) return t;
    }
    return null;
  }

  // -------------------------------------------------------------- search
  List<SOffer> search(String q, [SFilters? f]) {
    final query = q.trim().toLowerCase();
    final sem = f?.semester;
    final out = <SOffer>[];
    for (final t in tutors) {
      if ((!live && t.name == name) || blocked.value.contains(t.name)) continue;
      if (f != null) {
        if (f.verifiedOnly && !t.verified) continue;
        if (t.rating < f.minRating) continue;
        if (f.dept != null && t.dept != f.dept) continue;
        if (f.tonight && !t.freeTonight) continue;
        final day = f.day;
        if (day != null && !t.slots.any((s) => s.day == day && !s.booked)) continue;
      }
      for (final c in t.courses) {
        if (sem != null && c.semester != '$sem') continue;
        if (query.isNotEmpty &&
            !'${c.name} ${c.teacher} ${t.name}'.toLowerCase().contains(query)) {
          continue;
        }
        out.add(SOffer(t, c));
      }
    }
    out.sort((a, b) => b.tutor.rating.compareTo(a.tutor.rating));
    return out;
  }

  List<SCourseInfo> get popularCourses {
    final m = <String, List<SOffer>>{};
    for (final o in search('')) {
      m.putIfAbsent(o.course.name, () => []).add(o);
    }
    final list = m.entries.map((e) {
      final os = e.value;
      final rated = os.where((o) => o.tutor.isDemo || o.tutor.reviews > 0).toList();
      final avg = rated.isEmpty
          ? 0.0
          : rated.fold<double>(0, (s, o) => s + o.tutor.rating) / rated.length;
      return SCourseInfo(e.key, os.first.course.name, os.first.course.teacher,
          double.parse(avg.toStringAsFixed(1)), os.length);
    }).toList();
    list.sort((a, b) => b.tutors.compareTo(a.tutors));
    return list;
  }

  List<STutor> get topTutors {
    final list = tutors
        .where((t) => (live || t.name != name) && !blocked.value.contains(t.name))
        .toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return list.take(3).toList();
  }

  // ------------------------------------------------------------ bookings
  void touchBookings() => bookings.value = List<SBooking>.from(bookings.value);
  void touchThreads() => threads.value = List<SThread>.from(threads.value);
  void touchNotes() => notifications.value = List<SNote>.from(notifications.value);

  List<SBooking> get upcoming =>
      bookings.value.where((b) => b.status == SStatus.accepted).toList();
  List<SBooking> get pending =>
      bookings.value.where((b) => b.status == SStatus.pending).toList();
  List<SBooking> get past => bookings.value
      .where((b) =>
  b.status == SStatus.completed ||
      b.status == SStatus.declined ||
      b.status == SStatus.cancelled ||
      b.status == SStatus.noShow)
      .toList();

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mo = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  /// "Mon, 16 Nov"
  static String dayLabel(DateTime d) => '${_wd[d.weekday - 1]}, ${d.day} ${_mo[d.month - 1]}';

  /// Adds whole hours to "4:00 PM".
  static String addHours(String t, int h) {
    final p = t.split(' ');
    final hm = p[0].split(':');
    var h24 = (int.parse(hm[0]) % 12) + (p[1] == 'PM' ? 12 : 0) + h;
    h24 = h24 % 24;
    final ap = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${hm[1]} $ap';
  }

  SBooking request({
    required STutor tutor,
    required SCourse course,
    required SSlot slot,
    required DateTime date,
    required int hours,
    String note = '',
  }) {
    final b = SBooking(
      id: 'sb${DateTime.now().microsecondsSinceEpoch}',
      tutor: tutor,
      course: course,
      date: dayLabel(date),
      year: '${date.year}',
      time: slot.from,
      endTime: addHours(slot.from, hours),
      length: hours == 1 ? '1 hr' : '$hours hrs',
      note: note,
      status: SStatus.pending,
      requested: dayLabel(DateTime.now()),
      isDemo: !live,
    );
    bookings.value = [b, ...bookings.value];
    return b;
  }

  void cancel(SBooking b, String reason) {
    b.status = SStatus.cancelled;
    b.cancelReason = reason;
    b.cancelledLate = b.soon;
    b.timeProposed = false;
    touchBookings();
  }

  /// Student proposes a new time. Max 2 changes per booking.
  bool proposeChange(SBooking b, String date, String time, [String? year]) {
    if (b.reschedules >= 2) return false;
    b.reschedules++;
    b.timeProposed = true;
    b.proposedBy = 'student';
    b.proposedDate = date;
    b.proposedYear = year;
    b.proposedTime = time;
    touchBookings();
    return true;
  }

  void acceptChange(SBooking b) {
    final d = b.proposedDate, t = b.proposedTime, y = b.proposedYear;
    // Agreeing to the tutor's new time also confirms a pending request.
    if (live && b.status == SStatus.pending && b.proposedBy == 'tutor') {
      b.status = SStatus.accepted;
      b.acceptedOn = dayLabel(DateTime.now());
    }
    if (y != null) b.year = y;
    if (d != null) b.date = d;
    if (t != null) {
      b.time = t;
      b.endTime = addHours(t, b.length == '1 hr' ? 1 : 2);
    }
    b.timeProposed = false;
    b.proposedDate = null;
    b.proposedYear = null;
    b.proposedTime = null;
    touchBookings();
  }

  void declineChange(SBooking b) {
    b.timeProposed = false;
    b.proposedDate = null;
    b.proposedYear = null;
    b.proposedTime = null;
    touchBookings();
  }

  void markHappened(SBooking b) {
    b.status = SStatus.completed;
    touchBookings();
  }

  void reportNoShow(SBooking b) {
    b.status = SStatus.noShow;
    touchBookings();
  }

  void review(SBooking b, [int stars = 5, String text = '']) {
    b.reviewed = true;
    onReview?.call(b, stars, text);
    touchBookings();
  }

  // --------------------------------------------------------------- chats
  void send(SThread t, String text, {ChatAttachment? attachment}) {
    final trimmed = text.trim();
    if (t.readOnly || (trimmed.isEmpty && attachment == null)) return;
    t.messages.add(SMsg(
      trimmed,
      true,
      attachmentUrl: attachment?.url,
      attachmentType: attachment?.type,
      attachmentName: attachment?.name,
      attachmentSize: attachment?.sizeBytes,
    ));
    t.last = trimmed.isNotEmpty ? trimmed : attachment!.previewLabel;
    t.time = 'Now';
    touchThreads();
  }

  SThread? threadForTutor(String tutorId) {
    for (final t in threads.value) {
      if (t.tutorId == tutorId) return t;
    }
    return null;
  }

  bool get hasUnreadChats => threads.value.any((t) => t.unread > 0);
  bool get hasUnreadNotes => notifications.value.any((n) => n.unread);

  void markAllRead() {
    for (final n in notifications.value) {
      n.unread = false;
    }
    touchNotes();
  }

  // -------------------------------------------------------------- safety
  void block(STutor t) {
    if (!blocked.value.contains(t.name)) blocked.value = [...blocked.value, t.name];
    for (final b in bookings.value) {
      if (b.tutor.id == t.id &&
          (b.status == SStatus.accepted || b.status == SStatus.pending)) {
        b.status = SStatus.cancelled;
        b.cancelReason = 'Blocked';
      }
    }
    touchBookings();
  }

  void unblock(String tutorName) =>
      blocked.value = blocked.value.where((n) => n != tutorName).toList();

  // ---------------------------------------------------------------- seeds
  static List<STutor> _seedTutors() => const [
    STutor(
      id: 't1',
      name: 'Ayesha K.',
      initials: 'AK',
      dept: 'Computer Science',
      semester: '7',
      gender: 'Female',
      bio: 'Trees, graphs and past-paper tricks. Happy to explain with examples.',
      verified: true,
      freeTonight: true,
      rating: 4.9,
      reviews: 23,
      sessions: 41,
      courses: [
        SCourse('CS-201', 'Data Structures', 'Dr. Khan', 'A', '4'),
        SCourse('CS-301', 'Operating Systems', 'Dr. Aslam', 'A-', '5'),
      ],
      slots: [
        SSlot('Mon', '4:00 PM', '6:00 PM'),
        SSlot('Wed', '5:00 PM', '7:00 PM', booked: true),
        SSlot('Sat', '11:00 AM', '1:00 PM'),
      ],
      reviewList: [
        SReview('ZA', 'Zain A.', 5, 'Explained BFS and DFS so clearly.', '2 Nov'),
      ],
    ),
    STutor(
      id: 't2',
      name: 'Usman T.',
      initials: 'UT',
      dept: 'Computer Science',
      semester: '5',
      gender: 'Male',
      bio: 'Clear step-by-step solutions. Lots of practice problems.',
      verified: true,
      rating: 4.6,
      reviews: 14,
      sessions: 19,
      courses: [SCourse('CS-201', 'Data Structures', 'Dr. Khan', 'A', '3')],
      slots: [SSlot('Tue', '3:00 PM', '5:00 PM'), SSlot('Thu', '6:00 PM', '8:00 PM')],
      reviewList: [
        SReview('SN', 'Sana N.', 5, 'Very organised and on time.', '30 Oct'),
      ],
    ),
    STutor(
      id: 't3',
      name: 'Hamza R.',
      initials: 'HR',
      dept: 'Computer Science',
      semester: '5',
      gender: 'Male',
      bio: 'Sorting, searching and complexity.',
      verified: false,
      rating: 4.3,
      reviews: 5,
      sessions: 6,
      courses: [
        SCourse('CS-201', 'Data Structures & Algorithms', 'Ms. Rabia', 'A-', '5'),
      ],
      slots: [SSlot('Fri', '5:00 PM', '7:00 PM')],
    ),
    STutor(
      id: 't4',
      name: 'Bilal H.',
      initials: 'BH',
      dept: 'Computer Science',
      semester: '6',
      gender: 'Male',
      bio: 'Operating systems made simple. Scheduling and memory.',
      verified: true,
      rating: 4.7,
      reviews: 11,
      sessions: 17,
      courses: [
        SCourse('CS-201', 'Data Structures', 'Dr. Khan', 'A-', '3'),
        SCourse('CS-301', 'Operating Systems', 'Dr. Aslam', 'A-', '4'),
      ],
      slots: [SSlot('Wed', '5:00 PM', '7:00 PM'), SSlot('Thu', '5:00 PM', '7:00 PM')],
    ),
    STutor(
      id: 't5',
      name: 'Sana N.',
      initials: 'SN',
      dept: 'Software Eng.',
      semester: '6',
      gender: 'Female',
      bio: 'HTML, CSS, flexbox and JavaScript basics.',
      verified: true,
      rating: 4.8,
      reviews: 18,
      sessions: 27,
      courses: [SCourse('CS-310', 'Web Technologies', 'Dr. Aslam', 'A', '3')],
      slots: [SSlot('Fri', '5:00 PM', '7:00 PM'), SSlot('Sat', '11:00 AM', '1:00 PM')],
    ),
    STutor(
      id: 't6',
      name: 'Umar K.',
      initials: 'UK',
      dept: 'Electrical',
      semester: '5',
      gender: 'Male',
      bio: 'Probability and statistics with worked examples.',
      verified: true,
      rating: 4.5,
      reviews: 9,
      sessions: 12,
      courses: [SCourse('MTH-262', 'Probability', 'Dr. Farah', 'A-', '2')],
      slots: [SSlot('Tue', '4:00 PM', '6:00 PM')],
    ),
  ];

  static STutor _t(List<STutor> all, String id) => all.firstWhere((t) => t.id == id);

  static List<SBooking> _seedBookings(List<STutor> t) => [
    SBooking(
      id: 'sb1',
      tutor: _t(t, 't1'),
      course: _t(t, 't1').courses[0],
      date: 'Mon, 16 Nov',
      time: '4:00 PM',
      endTime: '5:00 PM',
      note: 'Trees and graph traversal',
      status: SStatus.accepted,
      link: 'meet.google.com/abc-defg',
      today: true,
      soon: true,
      requested: 'Fri, 13 Nov',
      acceptedOn: 'Sat, 14 Nov',
    ),
    SBooking(
      id: 'sb2',
      tutor: _t(t, 't1'),
      course: _t(t, 't1').courses[0],
      date: 'Sat, 21 Nov',
      time: '11:00 AM',
      endTime: '12:00 PM',
      status: SStatus.accepted,
      requested: 'Sun, 15 Nov',
      acceptedOn: 'Mon, 16 Nov',
    ),
    SBooking(
      id: 'sb3',
      tutor: _t(t, 't4'),
      course: _t(t, 't4').courses[0],
      date: 'Wed, 18 Nov',
      time: '5:00 PM',
      endTime: '6:00 PM',
      status: SStatus.pending,
      requested: 'Mon, 16 Nov',
    ),
    SBooking(
      id: 'sb4',
      tutor: _t(t, 't5'),
      course: _t(t, 't5').courses[0],
      date: 'Fri, 20 Nov',
      time: '5:00 PM',
      endTime: '6:00 PM',
      status: SStatus.pending,
      timeProposed: true,
      proposedBy: 'tutor',
      proposedDate: 'Sat, 21 Nov',
      proposedTime: '11:00 AM',
      requested: 'Sun, 15 Nov',
    ),
    SBooking(
      id: 'sb5',
      tutor: _t(t, 't5'),
      course: _t(t, 't5').courses[0],
      date: 'Sat, 7 Nov',
      time: '11:00 AM',
      endTime: '12:00 PM',
      status: SStatus.completed,
      requested: 'Wed, 4 Nov',
      acceptedOn: 'Thu, 5 Nov',
      tutorNotes: const [
        'Box model and flexbox basics',
        'Practice: build a 3-column layout',
        'Next time: JavaScript events',
      ],
      file: 'flexbox-cheatsheet.pdf',
      myNotes: 'Revise flexbox before the quiz.',
    ),
    SBooking(
      id: 'sb6',
      tutor: _t(t, 't2'),
      course: _t(t, 't2').courses[0],
      date: 'Tue, 3 Nov',
      time: '3:00 PM',
      endTime: '4:00 PM',
      status: SStatus.declined,
    ),
    SBooking(
      id: 'sb7',
      tutor: _t(t, 't4'),
      course: _t(t, 't4').courses[1],
      date: 'Fri, 30 Oct',
      time: '5:00 PM',
      endTime: '6:00 PM',
      status: SStatus.cancelled,
      cancelReason: 'Schedule clash',
    ),
  ];

  static List<SThread> _seedThreads() => [
    SThread(
      tutorId: 't1',
      name: 'Ayesha K.',
      initials: 'AK',
      course: 'Data Structures',
      session: 'Mon, 16 Nov · 4:00 PM',
      shortSession: 'Mon, 16 Nov',
      last: "Perfect. I'll share my past-paper notes before we start.",
      time: '2:10 PM',
      unread: 2,
      messages: const [
        SMsg('Hi! Which topics do you want to cover tonight?', false),
        SMsg('Trees and graph traversal, mostly BFS and DFS.', true),
        SMsg("Perfect. I'll share my past-paper notes before we start.", false),
        SMsg('Thank you!', true),
      ],
    ),
    SThread(
      tutorId: 't5',
      name: 'Sana N.',
      initials: 'SN',
      course: 'Web Technologies',
      session: 'Sat, 7 Nov · 11:00 AM',
      shortSession: 'Sat, 7 Nov',
      last: 'Session complete · chat is read-only',
      time: '7 Nov',
      readOnly: true,
      messages: const [
        SMsg('Thanks for the session!', true),
        SMsg('Happy to help. Good luck with the quiz.', false),
      ],
    ),
  ];

  static List<SNote> _seedNotes() => [
    SNote('Ayesha K. accepted your request',
        'Data Structures · Mon, 16 Nov · 4:00 PM', '5 min', 'Today', true),
    SNote('Session reminder', 'Data Structures starts in 1 hour', '1 h', 'Today', true),
    SNote('Bilal H. suggested a new time',
        'Wed, 18 Nov moved to Thu, 19 Nov · 5:00 PM', '3 h', 'Today', true),
    SNote('Write a review for Sana N.',
        'Your Web Technologies session is complete', '7 Nov', 'Earlier', false),
    SNote('Welcome to PrePeer', 'Your email is verified', '2 Nov', 'Earlier', false),
  ];
}