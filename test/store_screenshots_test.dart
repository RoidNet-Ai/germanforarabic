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

final _captureSubdir =
    Platform.environment['CAPTURE_SUBDIR'] ?? 'store_shots';
final _shotSize = Platform.environment['SHOT_SIZE'] ?? '1290x2796';
final _shotDpr = Platform.environment['SHOT_DPR'] ?? '3';

void main() {
  testWidgets(
    'store screenshots',
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
      final sdk =
          Platform.environment['FLUTTER_ROOT'] ??
          '${Platform.environment['HOME']}/flutter';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      await _font('Almarai', [
        'assets/fonts/almarai/Almarai-Regular.ttf',
        'assets/fonts/almarai/Almarai-Bold.ttf',
        'assets/fonts/almarai/Almarai-ExtraBold.ttf',
      ]);
      await _font('Noto Sans', [
        'assets/fonts/noto/NotoSans-Regular.ttf',
        'assets/fonts/noto/NotoSans-Bold.ttf',
      ]);

      final parts = _shotSize.split('x');
      tester.view.physicalSize =
          Size(double.parse(parts[0]), double.parse(parts[1]));
      tester.view.devicePixelRatio = double.parse(_shotDpr);
      // A real phone draws the app below a status bar. Without this inset the
      // app bar sits flush against row 0 and the title has no clearance.
      tester.view.padding = FakeViewPadding(top: 24 * double.parse(_shotDpr));
      addTearDown(tester.view.reset);

      for (final lang in ['en', 'ar']) {
        SharedPreferences.setMockInitialValues({'locale': lang});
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
        Future<void> shoot() async {
          n++;
          await settle();
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: double.parse(_shotDpr));
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            final file = File('build/store_shots/$_captureSubdir/$lang/$n.png')
              ..createSync(recursive: true);
            file.writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }

        // Scroll a list to its end so the last card stops cleanly above the
        // bottom bar instead of being cut by it.
        Future<void> jumpToEnd() async {
          final s = tester.state<ScrollableState>(find.byType(Scrollable).first);
          s.position.jumpTo(s.position.maxScrollExtent);
          await settle();
        }

        Future<void> jumpToTop() async {
          final s = tester.state<ScrollableState>(find.byType(Scrollable).first);
          s.position.jumpTo(0);
          await settle();
        }

        // A list builds only what it can show, so the chips at the top are gone
        // once it has been scrolled away. jumpToTop puts them back before the
        // next tap.
        await tester.pump(const Duration(seconds: 1));
        await jumpToEnd();
        await shoot(); // 1: learn home, scrolled to a clean end
        await jumpToTop();

        // 2: lessons (two pack chips come first, then Sounds/Lessons/Dialogues/Words)
        await tester.tap(find.byType(ChoiceChip).at(3));
        await settle();
        await shoot();

        // 3: words
        await tester.tap(find.byType(ChoiceChip).at(5));
        await settle();
        for (final e in find.byType(Scrollable).evaluate()) {
          final s = (e as StatefulElement).state as ScrollableState;
          debugPrint('SCROLLABLE ${s.position.axis} max=${s.position.maxScrollExtent} '
              'px=${s.position.pixels} viewport=${s.position.viewportDimension}');
        }
        await jumpToEnd();
        {
          final st = tester.state<ScrollableState>(find.byType(Scrollable).first);
          debugPrint('AFTER JUMP px=${st.position.pixels} max=${st.position.maxScrollExtent}');
        }
        await shoot();
        {
          final st = tester.state<ScrollableState>(find.byType(Scrollable).first);
          debugPrint('AFTER SHOOT px=${st.position.pixels}');
        }
        await jumpToTop();

        // 4: practice tab
        await tester.tap(find.byType(NavigationDestination).at(1));
        await settle();
        await shoot();

        // 5: a quiz question
        await tester.tap(find.byType(FilledButton).first);
        await settle();
        await shoot();

        // 6: progress tab
        await tester.tap(find.byType(NavigationDestination).at(2));
        await settle();
        await shoot();

        // 7: info tab
        await tester.tap(find.byType(NavigationDestination).at(3));
        await settle();
        await shoot();

        // 8: settings tab
        await tester.tap(find.byType(NavigationDestination).at(4));
        await settle();
        await shoot();

        // 9: dialogues (learn tab, dialogues chip)
        await tester.tap(find.byType(NavigationDestination).at(0));
        await settle();
        await tester.tap(find.byType(ChoiceChip).at(4));
        await settle();
        await shoot();

        // 10: the second pack, sounds
        await tester.tap(find.byType(ChoiceChip).at(1));
        await settle();
        await tester.tap(find.byType(ChoiceChip).at(2));
        await settle();
        await shoot();
      }
    },
  );
}
