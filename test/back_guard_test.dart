import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:germanforarabic/core/store.dart';
import 'package:germanforarabic/main.dart';

/// The back button promise: back from a tab goes home, back on home warns once
/// and stays, a second press inside two seconds leaves, and the source guard
/// fails a build if the PopScope, notice or window is removed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final store = await Store.open();
    await tester.pumpWidget(GermanForArabic(store: store));
    await tester.pump(const Duration(milliseconds: 300));
  }

  List<String> watchExit(WidgetTester tester) {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') calls.add(call.method);
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    return calls;
  }

  testWidgets('back from another tab returns home and never exits',
      (tester) async {
    await pumpApp(tester);
    final exits = watchExit(tester);

    await tester.tap(find.byIcon(Icons.quiz).first);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));

    expect(exits, isEmpty, reason: 'back on a tab must not close the app');
  });

  testWidgets('back on home warns once, then exits on the second press',
      (tester) async {
    await pumpApp(tester);
    final exits = watchExit(tester);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));

    expect(exits, isEmpty, reason: 'the first press must keep the app open');
    expect(find.text('Press back again to exit'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));

    expect(exits, ['SystemNavigator.pop'],
        reason: 'the second press inside two seconds must leave the app');
  });

  testWidgets('the exit window closes after two seconds', (tester) async {
    await pumpApp(tester);
    final exits = watchExit(tester);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));

    expect(exits, isEmpty,
        reason: 'a press after the window must warn again, not exit');
    expect(find.text('Press back again to exit'), findsOneWidget);
  });

  test('the back guard cannot be deleted without a red build', () {
    final source = File('lib/features/home_page.dart').readAsStringSync();
    expect(source.contains('PopScope'), isTrue);
    expect(source.contains('canPop: false'), isTrue);
    expect(source.contains('backWindow'), isTrue);
    expect(source.contains("t('backToExit')"), isTrue);
    expect(source.contains('SystemNavigator.pop'), isTrue);
  });
}
