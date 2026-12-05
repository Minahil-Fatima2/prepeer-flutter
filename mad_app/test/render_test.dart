import 'dart:io';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/gallery/gallery.dart';
import 'package:mad_app/ui/pp.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in [400, 500, 600, 700, 800]) {
    final f = File('assets/fonts/inter$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(f.buffer)));
  }
  await loader.load();
  final mi = FontLoader('MaterialIcons');
  final p = Platform.environment['FLUTTER_ROOT'] ?? '';
  final icons = File('$p/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    mi.addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await mi.load();
  }
}

void main() {
  testWidgets('render all screens', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 88, bottom: 0);
    Directory('out').createSync(recursive: true);
    final items = galleryItems();
    final errors = <String>[];
    for (var i = 0; i < items.length; i++) {
      final key = GlobalKey();
      final onErr = FlutterError.onError;
      FlutterError.onError = (d) => errors.add('${items[i].title}: ${d.exceptionAsString().split('\n').first}');
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: Pp.font, scaffoldBackgroundColor: Pp.bg),
          home: items[i].build(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.0);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('out/s${(i + 1).toString().padLeft(2, '0')}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
      FlutterError.onError = onErr;
    }
    File('out/errors.txt').writeAsStringSync(errors.join('\n'));
    File('out/titles.txt').writeAsStringSync(items.map((e) => e.title).join('\n'));
  });
}
