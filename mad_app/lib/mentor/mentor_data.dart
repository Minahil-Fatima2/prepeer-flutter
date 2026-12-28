import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../shared/chat_attachment.dart';
import '../data/when.dart';

/// Status of a booking, from the mentor's point of view.
enum BStatus { pending, accepted, completed, declined, studentCancelled, mentorCancelled, noShow }

class MBooking {
  final String id;
  final String course;
  final String student;
  final String initials;
  final String semester;
  final String studentId; // Firebase uid, empty for sample data
  bool awaitingStudent = false; // the mentor proposed a new time
  String? proposedYear;
  String? cancelReason;
  List<String> sharedNotes = [];
  List<String> noteFiles = [];
  String privateNotes = '';
  String date; // e.g. "Fri, 20 Nov"
  String year; // e.g. "2026"
  String time; // start time, e.g. "5:00 PM"
  String slot; // e.g. "4:00 – 6:00 PM"
  final String length;
  final String note;
  BStatus status;
  String? link;
  bool timeChange; // student asked for a new time
  String? proposedDate;
  String? proposedTime;
  String? changeReason;
  String requested;
  String acceptedOn;
  bool ended = false;
  final bool isDemo;

  MBooking({
    required this.id,
    required this.course,
    required this.student,
    required this.initials,
    this.semester = '4',
    this.studentId = '',
    required this.date,
    this.year = '2026',
    required this.time,
    this.slot = '',
    this.length = '1 hr',
    this.note = '',
    required this.status,
    this.link,
    this.timeChange = false,
    this.proposedDate,
    this.proposedTime,
    this.changeReason,
    this.requested = 'Tue, 17 Nov',
    this.acceptedOn = 'Wed, 18 Nov',
    this.isDemo = true,
  });

  String get line => '$student · $date · $time';
  String get dateLine => '$date $year';
}

class MCourse {
  String code;
  String name;
  String teacher;
  String semester;
  String grade;
  bool active;
  bool inReview;
  final String appId; // mentor application id, empty for sample data
  MCourse(this.code, this.name,
      {this.teacher = '',
      this.semester = '4',
      this.grade = 'A',
      this.active = true,
      this.inReview = false,
      this.appId = ''});

  MCourse copy() => MCourse(code, name,
      teacher: teacher,
      semester: semester,
      grade: grade,
      active: active,
      inReview: inReview,
      appId: appId);

  bool sameAs(MCourse o) =>
      code == o.code && name == o.name && teacher == o.teacher && active == o.active;
}

class MSlot {
  final String day;
  final String from;
  final String to;
  const MSlot(this.day, this.from, this.to);
}

class MMessage {
  final String text;
  final bool mine;

  /// Firestore id; null until the message has been sent.
  final String? id;
  final String? attachmentUrl;
  final String? attachmentType; // 'image', 'video', or 'pdf'
  final String? attachmentName;
  final int? attachmentSize;

  const MMessage(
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

class MThread {
  final String name;
  final String initials;
  final String otherId; // student uid, empty for sample data
  String course;
  String session; // e.g. "Fri, 20 Nov · 5:00 PM"
  String shortSession; // e.g. "Fri, 20 Nov"
  String last;
  String time;
  int unread;
  bool readOnly;

  /// True once the booked session is over (the chat itself stays open).
  bool sessionDone = false;
  bool seenByOther = true;
  final List<MMessage> messages;
  MThread({
    this.otherId = '',
    required this.name,
    required this.initials,
    required this.course,
    required this.session,
    required this.shortSession,
    required this.last,
    required this.time,
    this.unread = 0,
    this.readOnly = false,
    required List<MMessage> messages,
  }) : messages = List<MMessage>.of(messages);
}

class MReview {
  final String initials;
  final String name;
  final int stars;
  final String text;
  final String date;
  const MReview(this.initials, this.name, this.stars, this.text, this.date);
}

class MNotification {
  final String title;
  final String sub;
  final String time;
  final String group; // Today / Earlier
  bool unread;
  final String id;
  MNotification(this.title, this.sub, this.time, this.group, this.unread, {this.id = ''});
}

enum Approval { none, pending, approved, rejected }

/// Data for Mentor mode. It starts with sample data (used by the gallery and
/// tests). For a signed-in account [goLive] empties it and LiveSync fills it
/// from Firestore.
class MentorStore {
  MentorStore._();
  static final MentorStore I = MentorStore._();

  final approval = ValueNotifier<Approval>(Approval.approved);
  String rejectReason = 'the transcript image was unreadable';

  final bookings = ValueNotifier<List<MBooking>>(_seedBookings());
  final courses = ValueNotifier<List<MCourse>>(_seedCourses());
  final slots = ValueNotifier<List<MSlot>>(const [
    MSlot('Mon', '4:00 PM', '6:00 PM'),
    MSlot('Wed', '5:00 PM', '7:00 PM'),
    MSlot('Sat', '11:00 AM', '1:00 PM'),
  ]);
  final threads = ValueNotifier<List<MThread>>(_seedThreads());
  final notifications = ValueNotifier<List<MNotification>>(_seedNotifications());
  List<MReview> reviews = const <MReview>[
    MReview('MS', 'Maryam S.', 5, 'Very patient. Cleared my doubts on trees.', '7 Nov'),
    MReview('ZA', 'Zain A.', 5, 'Explained BFS and DFS so clearly.', '2 Nov'),
    MReview('UK', 'Umar K.', 4, 'Good session, a little rushed at the end.', '28 Oct'),
  ];

  // Notification settings (mentor)
  final notifSettings = ValueNotifier<List<bool>>([true, true, true, true, true]);
  // Edit profile
  String bio = 'Trees, graphs and past-paper tricks.';
  String name = 'Ahmad Ali';
  String department = 'Computer Science';
  String semester = '4';

  /// True once a real account is signed in.
  bool live = false;

  /// Latest rejected application (teacher holds the date it was sent).
  MCourse? rejected;

  /// Changes whenever name, bio or reviews change.
  final profile = ValueNotifier<int>(0);
  void touchProfile() => profile.value++;

  /// Removes every sample record before a real account's data arrives.
  void goLive(AppUser u) {
    live = true;
    name = u.name;
    department = u.dept.isEmpty ? 'Computer Science' : u.dept;
    semester = u.semester.isEmpty ? '1' : u.semester;
    bio = u.bio;
    rejected = null;
    rejectReason = u.rejectReason.isEmpty ? 'not given' : u.rejectReason;
    bookings.value = [];
    courses.value = [];
    slots.value = [];
    threads.value = [];
    notifications.value = [];
    reviews = [];
    touchProfile();
  }

  // The sample numbers are only shown by the gallery.
  int get sessionsTaught =>
      live ? bookings.value.where((b) => b.status == BStatus.completed).length : 18;
  int get reviewCount => live ? reviews.length : 23;
  String get ratingText {
    if (!live) return '4.9';
    if (reviews.isEmpty) return '–';
    return (reviews.fold<int>(0, (a, r) => a + r.stars) / reviews.length).toStringAsFixed(1);
  }

  int starPercent(int stars) {
    if (!live) return const [0, 0, 2, 12, 86][stars - 1];
    if (reviews.isEmpty) return 0;
    return (reviews.where((r) => r.stars == stars).length * 100 / reviews.length).round();
  }

  String codeFor(String courseName) {
    for (final c in courses.value) {
      if (c.name == courseName) return c.code;
    }
    return '';
  }

  MThread threadFor(MBooking b) {
    for (final t in threads.value) {
      if (live ? t.otherId == b.studentId : t.name == b.student) return t;
    }
    final t = MThread(
      otherId: b.studentId,
      name: b.student,
      initials: b.initials,
      course: b.course,
      session: '${b.date} · ${b.time}',
      shortSession: b.date,
      last: '',
      time: 'Now',
      messages: [],
    );
    threads.value = [t, ...threads.value];
    return t;
  }

  void touchBookings() => bookings.value = List<MBooking>.from(bookings.value);
  void touchCourses() => courses.value = List<MCourse>.from(courses.value);
  void touchThreads() => threads.value = List<MThread>.from(threads.value);

  void send(MThread t, String text, {ChatAttachment? attachment}) {
    final trimmed = text.trim();
    if (t.readOnly || (trimmed.isEmpty && attachment == null)) return;
    t.messages.add(MMessage(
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

  List<MBooking> get pendingRequests =>
      bookings.value.where((b) => b.status == BStatus.pending).toList();
  List<MBooking> get upcoming =>
      bookings.value.where((b) => b.status == BStatus.accepted).toList();
  List<MBooking> get timeChanges =>
      bookings.value.where((b) => b.timeChange).toList();
  List<MBooking> get past => bookings.value
      .where((b) =>
          b.status == BStatus.completed ||
          b.status == BStatus.declined ||
          b.status == BStatus.studentCancelled ||
          b.status == BStatus.mentorCancelled ||
          b.status == BStatus.noShow)
      .toList();

  /// An accepted booking on the same date that overlaps with [b], if any.
  MBooking? clashFor(MBooking b) {
    for (final o in bookings.value) {
      if (o.id == b.id || o.status != BStatus.accepted) continue;
      if (o.date == b.date && o.time == b.time) return o;
    }
    return null;
  }

  void accept(MBooking b) {
    b.status = BStatus.accepted;
    if (live) b.acceptedOn = When.label(DateTime.now());
    touchBookings();
    if (live) return; // LiveSync opens the chat in Firestore
    // Chats open once a request is accepted.
    if (!threads.value.any((t) => t.name == b.student)) {
      threads.value = [
        MThread(
          name: b.student,
          initials: b.initials,
          course: b.course,
          session: '${b.date} · ${b.time}',
          shortSession: b.date,
          last: 'Request accepted',
          time: 'Now',
          messages: [MMessage('Hi ${b.student.split(' ').first}, your request is accepted.', true)],
        ),
        ...threads.value,
      ];
    }
  }

  void decline(MBooking b) {
    b.status = BStatus.declined;
    touchBookings();
  }

  static List<MBooking> _seedBookings() => [
        MBooking(
          id: 'b1',
          course: 'Data Structures',
          student: 'Ahmed Raza',
          initials: 'AR',
          semester: '4',
          date: 'Mon, 16 Nov',
          time: '4:00 PM',
          slot: '4:00 – 6:00 PM',
          note: 'Trees and graph traversal',
          status: BStatus.pending,
        ),
        MBooking(
          id: 'b2',
          course: 'Operating Systems',
          student: 'Zain Ali',
          initials: 'ZA',
          semester: '5',
          date: 'Fri, 20 Nov',
          time: '5:00 PM',
          slot: '5:00 – 6:00 PM',
          status: BStatus.accepted,
          timeChange: true,
          proposedDate: 'Sat, 21 Nov',
          proposedTime: '11:00 AM',
          changeReason: 'I have an exam on Friday evening.',
        ),
        MBooking(
          id: 'b3',
          course: 'Data Structures',
          student: 'Maryam S.',
          initials: 'MS',
          semester: '3',
          date: 'Mon, 23 Nov',
          time: '4:00 PM',
          slot: '4:00 – 6:00 PM',
          status: BStatus.accepted,
          link: 'meet.google.com/xyz-abcd-efg',
        ),
        MBooking(
          id: 'b4',
          course: 'Data Structures',
          student: 'Maryam S.',
          initials: 'MS',
          date: 'Sat, 7 Nov',
          time: '11:00 AM',
          status: BStatus.completed,
        ),
        MBooking(
          id: 'b5',
          course: 'Data Structures',
          student: 'Usman T.',
          initials: 'UT',
          date: 'Tue, 3 Nov',
          time: '3:00 PM',
          status: BStatus.declined,
        ),
        MBooking(
          id: 'b6',
          course: 'Operating Systems',
          student: 'Bilal H.',
          initials: 'BH',
          date: 'Fri, 30 Oct',
          time: '5:00 PM',
          status: BStatus.studentCancelled,
        ),
      ];

  static List<MCourse> _seedCourses() => [
        MCourse('CS-201', 'Data Structures', teacher: 'Dr. Khan', grade: 'A'),
        MCourse('CS-301', 'Operating Systems', teacher: 'Dr. Aslam', grade: 'A-'),
        MCourse('MTH-262', 'Probability', teacher: 'Ms. Hina', active: false),
        MCourse('CS-310', 'Web Technologies', teacher: 'Dr. Farooq', inReview: true),
      ];

  static List<MThread> _seedThreads() => [
        MThread(
          name: 'Zain Ali',
          initials: 'ZA',
          course: 'Operating Systems',
          session: 'Fri, 20 Nov · 5:00 PM',
          shortSession: 'Fri, 20 Nov',
          last: 'Sir, can we start with scheduling?',
          time: '1:40 PM',
          unread: 1,
          messages: const [
            MMessage('Sir, can we start with scheduling?', false),
            MMessage('Sure. Round robin first, then priority.', true),
            MMessage("I'll send the meeting link tonight.", true),
          ],
        ),
        MThread(
          name: 'Maryam S.',
          initials: 'MS',
          course: 'Data Structures',
          session: 'Sat, 7 Nov · 11:00 AM',
          shortSession: 'Sat, 7 Nov',
          last: 'Session complete · chat is read-only',
          time: '7 Nov',
          readOnly: true,
          messages: const [
            MMessage('Thank you for the session!', false),
            MMessage('You are welcome. Good luck with the quiz.', true),
          ],
        ),
      ];

  static List<MNotification> _seedNotifications() => [
        MNotification('New request from Ahmed Raza',
            'Data Structures · Mon, 16 Nov · 4:00 PM', '10 min', 'Today', true),
        MNotification('Zain Ali proposed a new time',
            'Fri, 20 Nov moved to Sat, 21 Nov', '2 h', 'Today', true),
        MNotification('Session reminder',
            'Operating Systems starts in 1 hour', '1 h', 'Today', false),
        MNotification('Maryam S. left you a review', '5 stars', '7 Nov', 'Earlier', false),
        MNotification('Your application was approved',
            'You can now accept requests', '5 Nov', 'Earlier', false),
      ];
}
