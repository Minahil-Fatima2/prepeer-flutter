import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

import 'gallery/gallery.dart';
import 'ui/pp.dart';

/// Opens a list of every mentor and admin screen (for review):
///   flutter run -t lib/main_gallery.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const _GalleryApp());
}

class _GalleryApp extends StatelessWidget {
  const _GalleryApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PrePeer gallery',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: Pp.font, scaffoldBackgroundColor: Pp.bg),
        home: const GalleryScreen(),
      );
}
