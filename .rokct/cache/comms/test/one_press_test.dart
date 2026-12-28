// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.
import 'package:base_sdk/base_sdk.dart';
import 'package:comms_sdk/comms_sdk.dart';
import 'package:comms_sdk/src/translations/comms_af_translations.dart';
import 'package:comms_sdk/src/translations/comms_en_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// One press for any app (queue item 314), here as an app that is not Sticks.
const _ch = MethodChannel('rokct.comms_sdk/one_press');

void main() {
  late List<String> said, calls;
  late bool assistant, opens;
  late BlindModeSetting setting;

  setUpAll(() {
    BundledTranslations.register('en', kCommsEnTranslations);
    BundledTranslations.register('af', kCommsAfTranslations);
  });
  setUp(() {
    said = [];
    calls = [];
    assistant = false;
    opens = true;
    onePressSwitchedOn = true;
    BlindSession.sayHook = said.add;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(_ch, (c) async {
      calls.add(c.method);
      return switch (c.method) {
        'isAssistant' => assistant,
        'openAssistSettings' => opens,
        'launchAction' => OnePress.assistAction,
        _ => null,
      };
    });
  });
  tearDown(() {
    onePressSwitchedOn = false;
    BlindSession.sayHook = null;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(_ch, null);
  });

  Future<void> openStep(WidgetTester t, {Future<String?> Function()? who}) async {
    setting = BlindModeSetting.memory();
    await setting.set('b1', onePress: true);
    await t.pumpWidget(MaterialApp(
      home: ListenableBuilder(
        listenable: setting,
        builder: (_, __) => setting.onePressPending
            ? BlindOnePressScreen(who: who ?? () async => 'Thandi', appName: 'Bible', laterIn: 'Settings', onDone: setting.finishOnePress)
            : const Text('blind mode'),
      ),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> press(WidgetTester t, LogicalKeyboardKey k) async {
    await t.sendKeyDownEvent(k);
    await t.sendKeyUpEvent(k);
    await t.pump(const Duration(milliseconds: 500));
  }

  test('off unless the app switches it on: the phone is never asked', () async {
    onePressSwitchedOn = false;
    assistant = true;
    expect(onePressOffered, isFalse);
    expect(await OnePress.launched(), isFalse);
    expect(await OnePress.isAssistant(), isFalse);
    expect(await OnePress.openSettings(), isFalse);
    expect(calls, isEmpty);
  });

  test('switched on, a press on the assistant button is heard', () async {
    expect(onePressOffered, isTrue);
    expect(await OnePress.launched(), isTrue);
  });

  test('the step is kept with blind mode, and cleared with it', () async {
    final s = BlindModeSetting.memory();
    await s.set('b1');
    expect(s.onePressPending, isFalse);
    await s.set('b1', onePress: true);
    expect(s.onePressPending, isTrue);
    await s.finishOnePress();
    expect(s.onePressPending, isFalse);
    expect(s.partner, 'b1');
    await s.set('b1', onePress: true);
    await s.set(null);
    expect(s.onePressPending, isFalse);
  });

  testWidgets('the step says the app\'s own name, and picking it goes on', (t) async {
    await openStep(t);
    expect(said.last, contains('Blind mode is on for Thandi'));
    expect(said.last, contains('then choose Bible, then go back to Bible'));
    expect(find.text('Choose Bible as your digital assistant app'), findsOneWidget);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(calls, contains('openAssistSettings'));
    assistant = true;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(said.last, startsWith('One press is set up.'));
    expect(find.text('blind mode'), findsOneWidget);
  });

  testWidgets('back without picking the app says so and waits', (t) async {
    await openStep(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(said.last, startsWith('Bible is not your assistant app yet.'));
    expect(find.byType(BlindOnePressScreen), findsOneWidget);
  });

  testWidgets('skipping says where to find it later', (t) async {
    await openStep(t);
    // The test window is short, so the button sits below the fold.
    t.widget<TextButton>(find.byKey(const ValueKey('blind.press.skip'))).onPressed!();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(said.last, 'Skipped. You can set up one press later in Settings.');
    expect(find.text('blind mode'), findsOneWidget);
  });

  testWidgets('nobody to talk to any more: the step ends without a word', (t) async {
    await openStep(t, who: () async => null);
    expect(said, isEmpty);
    expect(find.text('blind mode'), findsOneWidget);
  });

  testWidgets('the settings page shows the app\'s words and opens the setting', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: OnePressPage(mark: Icon(Icons.book), title: 'Hear a verse with one press', paragraphs: ['First.', 'Second.'], appName: 'Bible'),
      ),
    ));
    expect(find.text('Hear a verse with one press'), findsOneWidget);
    expect(find.text('Second.'), findsOneWidget);
    expect(find.text('Choose Bible as your digital assistant app'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('one_press.open')));
    await t.pump();
    expect(calls, ['openAssistSettings']);
    expect(find.byKey(const ValueKey('one_press.failed')), findsNothing);
    opens = false;
    await t.tap(find.byKey(const ValueKey('one_press.open')));
    await t.pump();
    expect(find.byKey(const ValueKey('one_press.failed')), findsOneWidget);
  });

  test('the words name no app, in both languages', () {
    for (final words in [kCommsEnTranslations, kCommsAfTranslations]) {
      final own = words.entries.where((e) => e.key.startsWith('one_press_')).toList();
      expect(own, hasLength(17));
      for (final e in own) {
        expect(e.value.contains('Stick'), isFalse, reason: e.key);
      }
    }
  });
}
