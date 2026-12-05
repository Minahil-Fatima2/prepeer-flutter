import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/auth/auth_service.dart';
import 'package:mad_app/screens/dashboard_screen.dart';
import 'package:mad_app/ui/pp.dart';

Future<void> _show(WidgetTester t, String role) async {
  await t.runAsync(() async {
    final loader = FontLoader('Inter');
    for (final w in [400, 500, 600, 700, 800]) {
      final f = File('assets/fonts/inter$w.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(f.buffer)));
    }
    await loader.load();
  });
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: Pp.font),
    home: DashboardScreen(
      user: AppUser(id: '1', name: 'Ahmad Ali', email: 'a@students.cuisahiwal.edu.pk', role: role, isVerified: true),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('mentor account opens the mentor dashboard', (t) async {
    await _show(t, 'mentor');
    expect(find.text('Tutor dashboard'), findsOneWidget);
  });

  testWidgets('admin account opens mentor approvals', (t) async {
    await _show(t, 'admin');
    expect(find.text('Mentor approvals'), findsOneWidget);
  });
}
