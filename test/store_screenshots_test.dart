// Store screenshots. Run locally with:
//   STORE_SHOTS=1 flutter test test/store_screenshots_test.dart
// Output: build/store_shots/<lang>/<n>.png at 1290x2796. Not part of CI.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:germanforarabic/main.dart';
import 'package:germanforarabic/core/store.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// Builds the store face from stock sources and returns its paths.
///
/// The face the store frames used to load lived at /home/sandbox and could
/// not be rebuilt anywhere else. This runs tool/merge_store_fonts.py, which
/// merges the Flutter SDK's own Roboto with the stock Noto faces, and fails
/// loudly if that is not possible - a silent fallback would render a face
/// the app does not draw.
List<String> _storeFonts() {
  final script = File('tool/merge_store_fonts.py');
  if (!script.existsSync()) {
    fail('store fonts: ${script.path} is missing.');
  }
  final run = Process.runSync('python3', [script.path]);
  if (run.exitCode != 0) {
    fail(
      'store fonts: merge_store_fonts.py failed (exit ${run.exitCode}).\n'
      '${run.stdout}${run.stderr}',
    );
  }
  final paths = [
    'build/store_fonts/NotoMerged-Regular.ttf',
    'build/store_fonts/NotoMerged-Bold.ttf',
  ];
  for (final path in paths) {
    final face = File(path);
    if (!face.existsSync() || face.lengthSync() < 10000) {
      fail('store fonts: merge produced no usable $path');
    }
  }
  return paths;
}

void main() {
  testWidgets(
    'store screenshots',
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sdk =
          Platform.environment['FLUTTER_ROOT'] ??
          '${Platform.environment['HOME']}/flutter';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      await _font('Roboto', _storeFonts());

      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final store = await Store.open();
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: GermanForArabic(store: store),
        ),
      );

      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      var n = 0;
      var lang = 'en';
      Future<void> shoot() async {
        n++;
        await settle();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/store_shots/$lang/$n.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      await tester.pump(const Duration(seconds: 1));
      Future<void> run() async {
        await tester.tap(find.byIcon(Icons.school));
        await settle();
        await shoot();
        await tester.tap(find.byType(ChoiceChip).at(3));
        await settle();
        await tester.tap(find.byType(ExpansionTile).at(2));
        await settle();
        await shoot();
        await tester.tap(find.byIcon(Icons.quiz));
        await settle();
        await shoot();
        await tester.tap(find.byType(FilledButton).at(0));
        await settle();
        await shoot();
        await tester.tap(find.byType(OutlinedButton).at(1));
        await settle();
        await shoot();
        await tester.tap(find.byIcon(Icons.insights));
        await settle();
        await shoot();
      }

      await run();
      await tester.tap(find.byIcon(Icons.settings));
      await settle();
      await tester.tap(find.text('العربية'));
      await settle();
      lang = 'ar';
      n = 0;
      await run();
    },
  );
}
