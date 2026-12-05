import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/screens/login_screen.dart';
import 'package:mad_app/ui/pp.dart';

void main() {
  testWidgets('login screen has the admin link, and it opens Admin log in', (t) async {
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
        theme: ThemeData(fontFamily: Pp.font), home: const LoginScreen()));
    await t.pumpAndSettle();

    expect(find.textContaining('Create an account', findRichText: true), findsOneWidget);
    expect(find.textContaining('Admin log in', findRichText: true), findsOneWidget);

    await t.tap(find.textContaining('Admin log in', findRichText: true));
    await t.pumpAndSettle();
    expect(find.text('For PrePeer staff only'), findsOneWidget);
    expect(find.text('Log in as admin'), findsOneWidget);

    await t.tap(find.textContaining('Student and mentor log in', findRichText: true));
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
