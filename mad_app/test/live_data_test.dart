import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/admin/admin_service.dart';
import 'package:mad_app/auth/auth_service.dart';
import 'package:mad_app/data/live_sync.dart';
import 'package:mad_app/data/student_data.dart';
import 'package:mad_app/mentor/mentor_data.dart';
import 'package:mad_app/mentor/mentor_verification_service.dart';
import 'package:mad_app/shared/report_screens.dart';
import 'package:mad_app/student/student_booking_flow.dart';
import 'package:mad_app/mentor/mentor_profile.dart';
import 'package:mad_app/mentor/mentor_reviews.dart';
import 'package:mad_app/mentor/mentor_shell.dart';
import 'package:mad_app/student/student_chat.dart';
import 'package:mad_app/student/student_shell.dart';
import 'package:mad_app/ui/pp.dart';

const mentor = AppUser(
    id: 'mentor1',
    name: 'Bilal Ahmed',
    email: 'm@students.cuisahiwal.edu.pk',
    role: 'student',
    isVerified: true,
    dept: 'Computer Science',
    semester: '6',
    mentorStatus: 'approved');
const student = AppUser(
    id: 'student1',
    name: 'Sara Khan',
    email: 's@students.cuisahiwal.edu.pk',
    role: 'student',
    isVerified: true,
    dept: 'Computer Science',
    semester: '3');

Future<FakeFirebaseFirestore> seed() async {
  final db = FakeFirebaseFirestore();
  for (final u in [mentor, student]) {
    await db.collection('users').doc(u.id).set({
      'name': u.name,
      'role': 'student',
      'dept': u.dept,
      'semester': u.semester,
      'mentorStatus': u.mentorStatus,
    });
  }
  await db.collection('mentorApplications').add({
    'uid': mentor.id,
    'code': 'CS-201',
    'courseName': 'Data Structures',
    'teacher': 'Dr. Khan',
    'grade': 'A',
    'semester': '6',
    'courseSemester': '3',
    'status': 'approved',
    'createdAt': Timestamp.now(),
  });
  return db;
}

Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 60));

Future<void> login(AppUser u, FakeFirebaseFirestore db) async {
  LiveSync.I.stop();
  MentorStore.I.approval.value =
      u.mentorStatus == 'approved' ? Approval.approved : Approval.none;
  StudentStore.I.load(u);
  LiveSync.I.start(u, db);
  await tick();
}

Future<void> _fonts() async {
  final loader = FontLoader('Inter');
  for (final w in [400, 500, 600, 700, 800]) {
    final f = File('assets/fonts/inter$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(f.buffer)));
  }
  await loader.load();
}

void main() {
  final errors = <String>[];
  LiveSync.report = errors.add;
  tearDown(() {
    LiveSync.I.stop();
    expect(errors, isEmpty);
  });

  test('a new account sees no sample data', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc(student.id).set({'name': student.name, 'mentorStatus': 'none'});
    await login(student, db);

    final s = StudentStore.I, m = MentorStore.I;
    expect(s.tutors, isEmpty);
    expect(s.bookings.value, isEmpty);
    expect(s.threads.value, isEmpty);
    expect(s.notifications.value.map((n) => n.title), ['Welcome to PrePeer']);
    expect(m.bookings.value, isEmpty);
    expect(m.courses.value, isEmpty);
    expect(m.slots.value, isEmpty);
    expect(m.threads.value, isEmpty);
    expect(m.reviews, isEmpty);
    expect(m.sessionsTaught, 0);
    expect(m.ratingText, '–');
  });

  test('request, accept, chat, complete and review between two accounts', () async {
    final db = await seed();

    // The mentor adds availability and a bio: now visible to students.
    await login(mentor, db);
    expect(MentorStore.I.courses.value.single.code, 'CS-201');
    expect(MentorStore.I.courses.value.single.inReview, isFalse);
    MentorStore.I.slots.value = const [MSlot('Mon', '4:00 PM', '6:00 PM')];
    MentorStore.I.bio = 'Trees and graphs.';
    LiveSync.I.saveProfile();
    await tick();
    final pub = (await db.collection('mentors').doc(mentor.id).get()).data()!;
    expect((pub['courses'] as List).length, 1);
    expect((pub['slots'] as List).length, 1);

    // The student finds the mentor and sends a request.
    await login(student, db);
    final tutor = StudentStore.I.tutors.single;
    expect(tutor.name, mentor.name);
    expect(tutor.stars, 'New tutor');
    expect(StudentStore.I.search('data structures').length, 1);
    StudentStore.I.request(
        tutor: tutor,
        course: tutor.courses.first,
        slot: tutor.slots.first,
        date: DateTime.now().add(const Duration(days: 3)),
        hours: 1,
        note: 'Graphs please');
    await tick();
    expect(StudentStore.I.pending.length, 1);
    expect((await db.collection('bookings').get()).docs.single.data()['status'], 'pending');

    // The mentor accepts: the chat opens with a first message.
    await login(mentor, db);
    final request = MentorStore.I.pendingRequests.single;
    expect(request.student, student.name);
    expect(request.note, 'Graphs please');
    expect(MentorStore.I.notifications.value.first.title, 'New request from Sara Khan');
    MentorStore.I.accept(request);
    await tick();
    expect((await db.collection('bookings').get()).docs.single.data()['status'], 'accepted');
    expect(MentorStore.I.threads.value.single.messages.single.text,
        'Hi Sara, your request is accepted.');

    // The student reads it and replies.
    await login(student, db);
    expect(StudentStore.I.upcoming.length, 1);
    var thread = StudentStore.I.threads.value.single;
    expect(thread.unread, 1);
    expect(thread.readOnly, isFalse);
    expect(thread.messages.single.mine, isFalse);
    thread.unread = 0;
    StudentStore.I.touchThreads();
    StudentStore.I.send(thread, 'Thank you!');
    await tick();
    expect(thread.messages.length, 2);

    // The mentor sees the reply, adds a link, then proposes a new time.
    await login(mentor, db);
    final mt = MentorStore.I.threads.value.single;
    expect(mt.messages.last.text, 'Thank you!');
    expect(mt.unread, 1);
    final b = MentorStore.I.upcoming.single;
    b.link = 'meet.google.com/abc';
    b.awaitingStudent = true;
    b.proposedDate = 'Fri, 8 Jan';
    b.proposedYear = '2027';
    b.proposedTime = '5:00 PM';
    MentorStore.I.touchBookings();
    await tick();

    await login(student, db);
    var mine = StudentStore.I.upcoming.single;
    expect(mine.link, 'meet.google.com/abc');
    expect(mine.timeProposed, isTrue);
    expect(mine.proposedBy, 'tutor');
    StudentStore.I.acceptChange(mine);
    await tick();
    expect(mine.date, 'Fri, 8 Jan');
    expect(mine.year, '2027');
    mine.myNotes = 'Revise BFS';
    StudentStore.I.touchBookings();
    await tick();

    // The mentor marks it completed; the student leaves a review.
    await login(mentor, db);
    final done = MentorStore.I.upcoming.single;
    expect(done.date, 'Fri, 8 Jan');
    expect(done.awaitingStudent, isFalse);
    done.status = BStatus.completed;
    done.sharedNotes = ['BFS and DFS'];
    MentorStore.I.touchBookings();
    await tick();

    await login(student, db);
    mine = StudentStore.I.past.single;
    expect(mine.tutorNotes, ['BFS and DFS']);
    expect(mine.myNotes, 'Revise BFS');
    thread = StudentStore.I.threads.value.single;
    expect(thread.readOnly, isFalse);
    expect(thread.sessionDone, isTrue);
    StudentStore.I.review(mine, 4, 'Clear and patient.');
    await tick();
    expect(StudentStore.I.tutors.single.rating, 4.0);
    expect(StudentStore.I.tutors.single.sessions, 1);

    await login(mentor, db);
    expect(MentorStore.I.reviews.single.text, 'Clear and patient.');
    expect(MentorStore.I.ratingText, '4.0');
    expect(MentorStore.I.sessionsTaught, 1);
    expect(MentorStore.I.slots.value.length, 1);

    // Someone else sees none of it, only the public mentor.
    const other = AppUser(
        id: 'other1', name: 'New Person', email: 'n@x.pk', role: 'student', isVerified: true);
    await db.collection('users').doc(other.id).set({'name': other.name, 'mentorStatus': 'none'});
    await login(other, db);
    expect(StudentStore.I.bookings.value, isEmpty);
    expect(StudentStore.I.threads.value, isEmpty);
    expect(StudentStore.I.tutors.length, 1);
  });

  test('editing and deleting a course is remembered', () async {
    final db = await seed();
    await login(mentor, db);
    final c = MentorStore.I.courses.value.single;
    c.active = false;
    MentorStore.I.touchCourses();
    await tick();
    await login(mentor, db);
    expect(MentorStore.I.courses.value.single.active, isFalse);
    MentorStore.I.courses.value = [];
    await tick();
    await login(mentor, db);
    expect(MentorStore.I.courses.value, isEmpty);
  });

  test('an approved mentor is visible without opening the app again', () async {
    final db = await seed();
    await AdminService(db).publishApprovedMentors();
    await login(student, db);
    final t = StudentStore.I.tutors.single;
    expect(t.name, mentor.name);
    expect(t.courses.single.name, 'Data Structures');
    expect(t.slots, isEmpty);
    expect(StudentStore.I.search('bilal').length, 1);

    // The mentor opening the app keeps the profile.
    await login(mentor, db);
    expect((await db.collection('mentors').doc(mentor.id).get()).exists, isTrue);
    expect(MentorStore.I.courses.value.single.code, 'CS-201');
  });

  test('report with proof: ask, add, warn, block and unblock', () async {
    final db = await seed();
    final admin = AdminService(db);
    await admin.publishApprovedMentors();
    await db.collection('bookings').doc('b1').set({
      'studentId': student.id,
      'mentorId': mentor.id,
      'studentName': student.name,
      'mentorName': mentor.name,
      'courseName': 'Data Structures',
      'date': 'Mon, 14 Dec',
      'year': '2026',
      'time': '4:00 PM',
      'status': 'accepted',
      'createdAt': Timestamp.now(),
    });

    await login(student, db);
    LiveSync.I.submitReport(
        againstId: mentor.id,
        againstName: mentor.name,
        reason: 'Inappropriate messages',
        details: 'Rude messages.');
    await tick();
    var report = (await admin.fetchReports()).single;
    expect(report.against, mentor.name);
    expect(report.by, student.name);
    expect(report.proofUrls, isEmpty);

    await admin.requestProof(report);
    await tick();
    expect(LiveSync.I.myReports.value.single.status, 'proofRequested');
    expect(StudentStore.I.notifications.value.map((n) => n.title),
        contains('The admin asked for proof'));
    LiveSync.I.addProof(report.id, 'https://example.com/proof.png');
    await tick();
    report = (await admin.fetchReports()).single;
    expect(report.proofUrls, ['https://example.com/proof.png']);
    expect(report.proofRequested, isFalse);

    await admin.warn(report);
    await login(mentor, db);
    expect(LiveSync.I.warning.value!.reason, 'Inappropriate messages');
    LiveSync.I.acknowledgeWarning();
    await tick();
    await login(mentor, db);
    expect(LiveSync.I.warning.value, isNull);
    expect(LiveSync.I.banned.value, isNull);

    await admin.block(report);
    await tick();
    expect(LiveSync.I.banned.value, 'Inappropriate messages');
    expect((await db.collection('mentors').doc(mentor.id).get()).exists, isFalse);
    expect((await db.collection('bookings').doc('b1').get()).data()!['status'],
        'mentorCancelled');
    await login(student, db);
    expect(StudentStore.I.tutors, isEmpty);
    expect(LiveSync.I.myReports.value.single.outcome, 'Blocked');

    await admin.unblockUser(mentor.id);
    await tick();
    expect(StudentStore.I.tutors.single.name, mentor.name);
  });

  testWidgets('report screen sends the screenshot, and any time can be requested',
      (t) async {
    await t.runAsync(_fonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final db = await seed();
    await AdminService(db).publishApprovedMentors();
    final oldPick = ReportProof.pick, oldUpload = ReportProof.upload;
    ReportProof.pick = () async => PickedProofFile(
        name: 'chat.png', bytes: Uint8List(8), mimeType: 'image/png', sizeBytes: 8);
    ReportProof.upload = (f) async => 'https://example.com/${f.name}';
    addTearDown(() {
      ReportProof.pick = oldPick;
      ReportProof.upload = oldUpload;
    });
    MentorStore.I.approval.value = Approval.none;
    LiveSync.I.stop();
    LiveSync.I.start(student, db);
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();

    await t.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: Pp.font),
        home: ReportPersonScreen(name: mentor.name, userId: mentor.id)));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('+ Add screenshot'));
    await t.pumpAndSettle();
    await t.tap(find.text('+ Add screenshot'));
    await t.pumpAndSettle();
    expect(find.textContaining('chat.png'), findsOneWidget);
    await t.tap(find.text('Submit report'));
    await t.pumpAndSettle();
    expect((await db.collection('reports').get()).docs.single.data()['proofUrls'],
        ['https://example.com/chat.png']);

    final tutor = StudentStore.I.tutors.single;
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: Pp.font),
        home: BookingRequestScreen(offer: SOffer(tutor, tutor.courses.first))));
    await t.pumpAndSettle();
    expect(find.text('Suggest a time'), findsOneWidget);
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    final booking = (await db.collection('bookings').get()).docs.single.data();
    expect(booking['mentorId'], mentor.id);
    expect(booking['time'], '4:00 PM');
    await t.pump(const Duration(seconds: 6));
    LiveSync.I.stop();
  });

  testWidgets('a refused request names what failed and recovers by itself', (t) async {
    final db = await seed();
    LiveSync.I.stop();
    LiveSync.I.start(student, db);
    await t.pump(const Duration(milliseconds: 100));
    var tries = 0;
    var got = 0;
    LiveSync.I.listenForTest<int>(
        'reviews',
        () => ++tries == 1
            ? Stream<int>.error(
                FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'))
            : Stream<int>.value(7),
        (v) => got = v);
    await t.pump();
    expect(LiveSync.I.problem.value, startsWith('Firebase refused: reviews.'));
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    expect(got, 7);
    expect(LiveSync.I.problem.value, isNull);
    errors.clear(); // the one message shown to the user above
    LiveSync.I.stop();
  });

  testWidgets('empty screens guide a new student', (t) async {
    await t.runAsync(_fonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc(student.id).set({'name': student.name, 'mentorStatus': 'none'});
    LiveSync.I.stop();
    MentorStore.I.approval.value = Approval.none;
    LiveSync.I.start(student, db);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: Pp.font), home: const StudentShell(user: student)));
    await t.pumpAndSettle();

    expect(find.text('Sara Khan'), findsOneWidget); // blue header shows the name
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('No mentors yet'), findsOneWidget);
    expect(find.textContaining('Ayesha'), findsNothing);
    await t.tap(find.text('Search').last);
    await t.pumpAndSettle();
    expect(find.text('No mentors yet'), findsOneWidget);
    await t.tap(find.text('Bookings').last);
    await t.pumpAndSettle();
    expect(find.text('No upcoming sessions'), findsOneWidget);
    await t.tap(find.text('Chats').last);
    await t.pumpAndSettle();
    expect(find.text('No chats yet'), findsOneWidget);
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    expect(find.text('Sara Khan'), findsOneWidget);
    LiveSync.I.stop();
  });

  testWidgets('empty screens guide a new mentor, and an open chat updates live', (t) async {
    await t.runAsync(_fonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final db = await seed();
    MentorStore.I.approval.value = Approval.approved;
    LiveSync.I.stop();
    LiveSync.I.start(mentor, db);
    await t.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: Pp.font), home: const MentorShell(user: mentor)));
    await t.pumpAndSettle();

    expect(find.text('Bilal Ahmed'), findsOneWidget);
    expect(find.text('Get ready to teach, Bilal'), findsOneWidget);
    expect(find.textContaining('Ahmed Raza'), findsNothing);
    await t.tap(find.text('Bookings').last);
    await t.pumpAndSettle();
    expect(find.text('No upcoming sessions'), findsOneWidget);
    await t.tap(find.text('Chats').last);
    await t.pumpAndSettle();
    expect(find.text('No chats yet'), findsOneWidget);
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    expect(find.text('New mentor'), findsOneWidget);
    await t.tap(find.text('My reviews'));
    await t.pumpAndSettle();
    expect(find.byType(MyReviewsScreen), findsOneWidget);
    expect(find.text('No reviews yet'), findsOneWidget);
    expect(find.byType(MentorProfileTab, skipOffstage: false), findsOneWidget);

    // Student side: an accepted booking, then a message arriving while open.
    LiveSync.I.stop();
    await db.collection('bookings').doc('b1').set({
      'studentId': student.id,
      'mentorId': mentor.id,
      'studentName': student.name,
      'mentorName': mentor.name,
      'courseName': 'Data Structures',
      'courseCode': 'CS-201',
      'date': 'Mon, 14 Dec',
      'year': '2026',
      'time': '4:00 PM',
      'hours': 1,
      'status': 'accepted',
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    });
    final chat = db.collection('chats').doc('${student.id}_${mentor.id}');
    await chat.set({
      'members': [student.id, mentor.id],
      'studentId': student.id,
      'mentorId': mentor.id,
      'mentorName': mentor.name,
      'studentName': student.name,
      'lastText': '',
      'lastAt': Timestamp.now(),
    });
    LiveSync.I.start(student, db);
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    final thread = StudentStore.I.threads.value.single;
    await t.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: Pp.font), home: StudentChatScreen(thread: thread)));
    await t.pumpAndSettle();
    await chat.collection('messages').add(
        {'senderId': mentor.id, 'text': 'See you on Monday', 'at': Timestamp.now()});
    await chat.set({
      'unread': {student.id: 1}
    }, SetOptions(merge: true));
    await t.pumpAndSettle();
    expect(find.text('See you on Monday'), findsOneWidget);
    expect(((await chat.get()).data()!['unread'] as Map)[student.id], 0);

    await t.enterText(find.byType(TextField), 'Great');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.text('Great'), findsOneWidget);
    expect((await chat.collection('messages').get()).docs.length, 2);
    LiveSync.I.stop();
  });
}
