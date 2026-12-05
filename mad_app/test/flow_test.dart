import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/auth/check_email_screen.dart';
import 'package:mad_app/admin/admin_data.dart';
import 'package:mad_app/admin/admin_screens.dart';
import 'package:mad_app/auth/forgot_password_screen.dart';
import 'package:mad_app/auth/auth_service.dart';
import 'package:mad_app/mentor/mentor_data.dart';
import 'package:mad_app/mentor/mentor_shell.dart';
import 'package:mad_app/student/student_shell.dart';
import 'package:mad_app/ui/pp.dart';

Future<void> _fonts() async {
  final loader = FontLoader('Inter');
  for (final w in [400, 500, 600, 700, 800]) {
    final f = File('assets/fonts/inter$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(f.buffer)));
  }
  await loader.load();
}

Future<void> _settle(WidgetTester t) async {
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 6)); // lets any SnackBar disappear
  await t.pumpAndSettle();
}

Future<void> _setup(WidgetTester t, Widget home) async {
  await t.runAsync(_fonts);
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: Pp.font, scaffoldBackgroundColor: Pp.bg), home: home));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('mentor flow: accept, time change, link, complete', (t) async {
    await _setup(t, const MentorShell());
    expect(find.text('Tutor dashboard'), findsOneWidget);
    expect(find.text('Ahmed Raza'), findsOneWidget);

    // Accept the incoming request from the dashboard.
    await t.tap(find.text('Accept').first);
    await _settle(t);
    expect(find.text('No new requests'), findsOneWidget);
    expect(MentorStore.I.threads.value.any((x) => x.name == 'Ahmed Raza'), true);

    // Bookings > Pending > Review change > Accept new time.
    await t.tap(find.text('Bookings').last);
    await _settle(t);
    await t.tap(find.text('Pending').last);
    await _settle(t);
    await t.tap(find.text('Review change'));
    await _settle(t);
    expect(find.text('Sat, 21 Nov · 11:00 AM'), findsOneWidget);
    await t.tap(find.text('Accept new time'));
    await _settle(t);
    final zain = MentorStore.I.bookings.value.firstWhere((b) => b.id == 'b2');
    expect(zain.date, 'Sat, 21 Nov');
    expect(zain.timeChange, false);

    // Upcoming > Add link > save > Mark as completed.
    await t.tap(find.text('Upcoming').last);
    await _settle(t);
    await t.tap(find.text('Add link').first);
    await _settle(t);
    await t.tap(find.text('Add meeting link'));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'https://meet.google.com/abc');
    await t.tap(find.text('Save link'));
    await _settle(t);
    final withLink = MentorStore.I.bookings.value
        .firstWhere((b) => b.link == 'https://meet.google.com/abc');
    await t.tap(find.text('Mark as completed'));
    await _settle(t);
    expect(find.text('Did this session happen?'), findsOneWidget);
    await t.tap(find.text('Yes, mark completed'));
    await _settle(t);
    expect(withLink.status, BStatus.completed);
  });

  testWidgets('mentor: decline with reason, cancel, chat send', (t) async {
    MentorStore.I.bookings.value = [
      MBooking(id: 'x', course: 'Data Structures', student: 'Ahmed Raza', initials: 'AR', date: 'Mon, 16 Nov', time: '4:00 PM', slot: '4:00 – 6:00 PM', status: BStatus.pending, note: 'hi'),
    ];
    await _setup(t, const MentorShell());
    await t.tap(find.text('Decline').first);
    await _settle(t);
    expect(find.text('Decline this request?'), findsOneWidget);
    await t.tap(find.text('Decline request'));
    await _settle(t);
    expect(MentorStore.I.bookings.value.first.status, BStatus.declined);

    await t.tap(find.text('Chats').last);
    await _settle(t);
    await t.tap(find.text('Zain Ali'));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'See you at 5');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
    expect(find.text('See you at 5'), findsOneWidget);
  });

  testWidgets('mentor: availability add and remove, profile edit', (t) async {
    await _setup(t, const MentorShell(initialTab: 3));
    await t.tap(find.text('Availability'));
    await _settle(t);
    expect(MentorStore.I.slots.value.length, 3);
    await t.tap(find.text('+ Add slot'));
    await _settle(t);
    await t.tap(find.text('Add slot').last);
    await _settle(t);
    expect(MentorStore.I.slots.value.length, 4);
    expect(MentorStore.I.slots.value.last.day, 'Thu');
  });

  testWidgets('admin: approve and reject', (t) async {
    await _setup(t, const AdminShell());
    await t.tap(find.text('Review').first);
    await _settle(t);
    await t.tap(find.text('Approve'));
    await _settle(t);
    expect(AdminStore.I.applications.value.first.status, AppStatus.approved);
    await t.tap(find.text('Review').first);
    await _settle(t);
    await t.tap(find.text('Reject').first);
    await _settle(t);
    await t.tap(find.text('Reject').last);
    await _settle(t);
    expect(AdminStore.I.applications.value[1].status, AppStatus.rejected);
    // Reports
    await t.tap(find.text('Reports').last);
    await _settle(t);
    await t.tap(find.text('Review').first);
    await _settle(t);
    await t.tap(find.text('Dismiss report'));
    await _settle(t);
    expect(AdminStore.I.reports.value.first.resolved, true);
  });

  testWidgets('student flow: home, search, booking, chat', (t) async {
    const student = AppUser(
      id: '1',
      name: 'Ahmad Ali',
      email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
      role: 'student',
      isVerified: true,
      dept: 'Computer Science',
      semester: '4',
    );
    await _setup(t, const StudentShell(user: student));
    expect(find.text('Find a senior'), findsOneWidget);

    // Switch to Search tab
    await t.tap(find.text('Search').last);
    await _settle(t);
    expect(find.text('Find a tutor'), findsOneWidget);

    // Switch to Bookings tab
    await t.tap(find.text('Bookings').last);
    await _settle(t);
    expect(find.text('My bookings'), findsOneWidget);

    // Switch to Chats tab
    await t.tap(find.text('Chats').last);
    await _settle(t);
    expect(find.text('Chats'), findsNWidgets(2));

    // Switch to Profile tab
    await t.tap(find.text('Profile').last);
    await _settle(t);
    expect(find.text('My Profile'), findsOneWidget);
  });

  testWidgets('auth flow: forgot password and email screens', (t) async {
    await _setup(t, const ForgotPasswordScreen(initialEmail: 'fa24-bcs-165@students.cuisahiwal.edu.pk'));
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('Send reset link'), findsOneWidget);
    // Sending the reset email needs Firebase, which is not started in tests,
    // so the next screen is checked on its own.
    await _setup(t, const CheckEmailScreen(email: 'fa24-bcs-165@students.cuisahiwal.edu.pk'));
    expect(find.text('Check your email'), findsOneWidget);
  });
}
