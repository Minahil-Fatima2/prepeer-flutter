import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/admin/admin_credentials.dart';
import 'package:mad_app/admin/admin_data.dart';
import 'package:mad_app/admin/admin_screens.dart';
import 'package:mad_app/auth/auth_service.dart';
import 'package:mad_app/controllers/app_controller.dart';
import 'package:mad_app/mentor/mentor_verification_service.dart';
import 'package:mad_app/ui/pp.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in [400, 500, 600, 700, 800]) {
    final f = File('assets/fonts/inter$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(f.buffer)));
  }
  await loader.load();
}

void main() {
  test('hardcoded admin credentials and email check', () {
    expect(kAdminEmail, 'admin@prepeer.app');
    expect(kAdminPassword.length, greaterThanOrEqualTo(12));
    expect(AuthService.instance.isAdminEmail('admin@prepeer.app'), isTrue);
    expect(AuthService.instance.isAdminEmail('student@students.cuisahiwal.edu.pk'), isFalse);
  });

  test('mentor verification validators check CGPA and bio', () {
    expect(MentorVerificationService.validateCgpa(''), isNotNull);
    expect(MentorVerificationService.validateCgpa('4.5'), isNotNull);
    expect(MentorVerificationService.validateCgpa('-1'), isNotNull);
    expect(MentorVerificationService.validateCgpa('3.75'), isNull);

    expect(MentorVerificationService.validateBio('short'), isNotNull);
    expect(
      MentorVerificationService.validateBio('Passed Data Structures with A; strong in graphs.'),
      isNull,
    );
  });

  test('GetX AppController tracks user and mentorStatus reactively', () {
    final c = AppController.to;
    const u = AppUser(
      id: 'u1',
      name: 'Test Student',
      email: 'fa24-bcs-001@students.cuisahiwal.edu.pk',
      role: 'student',
      isVerified: true,
      mentorStatus: 'none',
      isDemo: false,
    );
    c.setUser(u);
    expect(c.currentUser.value?.id, 'u1');
    expect(c.mentorStatus.value, 'none');

    c.updateMentorStatus('pending');
    expect(c.mentorStatus.value, 'pending');
    expect(c.currentUser.value?.mentorStatus, 'pending');
    c.clear();
  });

  test('Cloudinary config is populated and points to upload endpoint', () {
    expect(CloudinaryConfig.isConfigured, isTrue);
    expect(kCloudinaryCloudName, 'q7a174o0');
    expect(kCloudinaryUploadPreset, 'prepeer_unsigned');
    expect(
      CloudinaryConfig.imageUploadUri.toString(),
      'https://api.cloudinary.com/v1_1/q7a174o0/image/upload',
    );
  });

  testWidgets('AdminUsersTab shows protected DEMO users', (t) async {
    await t.runAsync(_loadFonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    expect(AdminStore.I.applications.value.every((a) => a.isDemo), isTrue);
    expect(AdminStore.I.users.value.every((u) => u.isDemo), isTrue);

    await t.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: Pp.font),
      home: const AdminUsersTab(),
    ));
    await t.pumpAndSettle();

    expect(find.text('Ayesha K.'), findsOneWidget);
    expect(find.text('DEMO'), findsWidgets);

    await t.tap(find.byIcon(Icons.lock_outline).first);
    await t.pumpAndSettle();
    expect(
      find.text('Demo records are protected and cannot be deleted.'),
      findsOneWidget,
    );
  });
}
