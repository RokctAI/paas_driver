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
import 'dart:async';
import 'dart:io' show SocketException;

import 'package:comms_sdk/comms_sdk.dart';
import 'package:comms_sdk/src/common/presentation/blind/blind_words.dart';
import 'package:comms_sdk/src/translations/comms_af_translations.dart';
import 'package:comms_sdk/src/translations/comms_en_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ears implements BlindEars, BlindHandsFree {
  bool ok = true, broken = false;
  String words = '';
  void Function()? silence;
  @override
  Future<bool> start(void Function(String) heard) async => broken ? throw PlatformException(code: 'recognizerNotAvailable') : ok;
  @override
  Future<String> finish() async => words;
  @override
  Future<void> cancel() async {}
  @override
  void handsFree(Duration pause, void Function() onSilence) => silence = onSilence;
}

/// Ears of a phone that asks for the microphone first.
class _AskingEars extends _Ears implements BlindEarsAsk {
  bool asks = true;
  final yes = Completer<bool>();
  @override
  Future<bool> willAsk() async => asks;
  @override
  Future<bool> start(void Function(String) heard) => asks ? yes.future : super.start(heard);
}

class _Partner extends BlindPartner {
  bool here = true, reachable = true;
  int stopped = 0;
  final sent = <String>[];
  final replies = <BlindReply>[];
  BlindAsk? pending;
  String? answered;
  bool off = false, began = false, closed = false;
  String? greeting;
  final changed = ChangeNotifier();

  @override
  String name = '';
  @override
  Listenable get changes => changed;
  @override
  String? get callGreeting => greeting;
  @override
  Future<bool> open() async {
    if (!reachable) throw const SocketException('no connection');
    name = 'Thandi';
    return here;
  }

  @override
  Future<void> stopSpeaking() async => stopped++;

  @override
  Future<BlindReply?> lastReply() async => replies.lastOrNull;
  @override
  Future<BlindAsk?> ask() async => pending;
  @override
  Future<void> send(String words) async => sent.add(words);
  @override
  Future<void> answer(BlindAsk ask, BlindChoice choice) async {
    answered = choice.key;
    pending = null;
  }

  @override
  Future<void> started({required void Function() onEnded}) async => began = true;
  @override
  Future<void> ended() async => closed = true;
  @override
  Future<void> turnOff() async => off = true;
}

void main() {
  late List<String> said;
  late _Ears ears;
  late _Partner partner;

  // As comms' boot hooks do in an app.
  setUpAll(() {
    BundledTranslations.register('en', kCommsEnTranslations);
    BundledTranslations.register('af', kCommsAfTranslations);
  });
  setUp(() {
    said = [];
    ears = _Ears();
    partner = _Partner();
    BlindSession.sayHook = said.add;
  });
  tearDown(() => BlindSession.sayHook = null);

  Future<void> open(WidgetTester t, {VoidCallback? onHangUp, Future<bool> Function(String)? voice}) async {
    await t.pumpWidget(MaterialApp(
      home: BlindModeScreen(
        partner: partner,
        ears: () => ears,
        appName: 'Sticks',
        onHangUp: onHangUp,
        voice: voice,
        callBuilder: (_, s) => Text(s.look.top, key: const ValueKey('call.top')),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> press(WidgetTester t, LogicalKeyboardKey k) async {
    await t.sendKeyDownEvent(k);
    await t.sendKeyUpEvent(k);
    await t.pump(const Duration(milliseconds: 500));
  }

  String big(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('blind.big'))).data!;

  testWidgets('opens with who it talks to and how to use it', (t) async {
    await open(t);
    expect(said.first, contains('Thandi'));
    expect(said.first, contains('Hold both volume keys'));
    expect(big(t), 'Press volume down to talk.');
    expect(partner.began, isTrue);
    await t.pumpWidget(const SizedBox());
    expect(partner.closed, isTrue);
  });

  testWidgets('volume down talks, volume up sends, the reply is said', (t) async {
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(big(t), 'Listening…');
    ears.words = 'what is on my calendar';
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    expect(partner.sent.single, 'what is on my calendar');
    expect(big(t), 'Sent. Working on it.');
    partner.replies.add(const BlindReply(id: 'r1', text: 'You have two meetings.'));
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(milliseconds: 500));
    expect(big(t), 'Reply');
    expect(said.last, 'Thandi: You have two meetings.');
    said.clear();
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    expect(said.single, 'Thandi: You have two meetings.');
  });

  testWidgets('a pushed change brings the reply without waiting', (t) async {
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    ears.words = 'hello';
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    partner.replies.add(const BlindReply(id: 'r1', text: 'Hi.'));
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    partner.changed.notifyListeners();
    await t.pump(const Duration(milliseconds: 100));
    expect(said.last, 'Thandi: Hi.');
  });

  testWidgets('volume down while listening cancels', (t) async {
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said.last, 'Cancelled.');
    expect(partner.sent, isEmpty);
  });

  testWidgets('no microphone is said aloud with the app name', (t) async {
    ears.ok = false;
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said.last, 'I can not hear on this phone. Ask someone to allow the microphone for Sticks.');
  });

  testWidgets('a phone that answers the microphone with an error is not met with silence', (t) async {
    ears.broken = true;
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said.last, 'I can not hear on this phone. Ask someone to allow the microphone for Sticks.');
    expect(big(t), 'Something went wrong. Press volume down to try again.');
  });

  testWidgets('the phone\'s own question for the microphone is said aloud, only when it comes', (t) async {
    final asking = _AskingEars();
    ears = asking;
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said.last, 'Your phone now asks on the screen if Sticks may use the microphone. Say yes there, or ask someone to do it for you.');
    expect(big(t), 'Press volume down to talk.');
    asking.yes.complete(true);
    await t.pump(const Duration(milliseconds: 500));
    expect(big(t), 'Listening…');
    asking.asks = false;
    said.clear();
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(big(t), 'Listening…');
    expect(said, ['Cancelled.']);
  });

  testWidgets('holding both volume keys three seconds turns blind mode off', (t) async {
    await open(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.audioVolumeDown);
    await t.sendKeyDownEvent(LogicalKeyboardKey.audioVolumeUp);
    expect(said.last, 'Keep holding to leave blind mode.');
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 1));
    expect(said, contains('Blind mode is off.'));
    expect(partner.off, isTrue);
  });

  testWidgets('a minute idle sleeps; a key only wakes it', (t) async {
    await open(t);
    await t.pump(const Duration(seconds: 61));
    expect(big(t), 'Sleeping.');
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    expect(big(t), 'Press volume down to talk.');
    expect(partner.sent, isEmpty);
  });

  testWidgets('someone who is gone turns blind mode off', (t) async {
    partner.here = false;
    await open(t);
    expect(partner.off, isTrue);
    expect(said.single, 'Blind mode is off.');
    await t.pump(const Duration(seconds: 1));
  });

  group('without a screen reader (agent queue item 234)', () {
    late List<(String, Completer<bool>)> voice;
    late List<String> announced;

    Future<bool> speak(String words) {
      final done = Completer<bool>();
      voice.add((words, done));
      return done.future;
    }

    // What the phone's screen reader would be given.
    void reader(WidgetTester t, {required bool on}) {
      BlindSession.sayHook = null;
      voice = [];
      announced = [];
      t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(accessibleNavigation: on);
      t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (m) async {
        if (m is Map && m['type'] == 'announce') announced.add((m['data'] as Map)['message'] as String);
        return null;
      });
      addTearDown(() {
        t.platformDispatcher.clearAccessibilityFeaturesTestValue();
        t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, null);
      });
    }

    testWidgets('the phone speaks, one line after the other', (t) async {
      reader(t, on: false);
      partner.pending = const BlindAsk(id: 'c1', question: 'Which day?', choices: [BlindChoice(key: 'mon', label: 'Monday')]);
      await open(t, voice: speak);
      expect(voice.map((v) => v.$1).single, contains('You are talking to Thandi'));
      voice.last.$2.complete(true);
      await t.pump();
      expect(voice.last.$1, startsWith('Thandi asks: Which day?'));
      expect(announced, isEmpty);
    });

    testWidgets('a press stops what is being said and what still waited', (t) async {
      reader(t, on: false);
      partner.pending = const BlindAsk(id: 'c1', question: 'Which day?', choices: [BlindChoice(key: 'mon', label: 'Monday')]);
      await open(t, voice: speak);
      await press(t, LogicalKeyboardKey.audioVolumeDown);
      expect(partner.stopped, 1);
      expect(big(t), 'Listening…');
      voice.last.$2.complete(true);
      await t.pump();
      expect(voice, hasLength(1), reason: 'the question would be heard as an answer');
      ears.words = 'hello there';
      await press(t, LogicalKeyboardKey.audioVolumeUp);
      expect(voice.last.$1, 'Sent. Working on it.');
    });

    testWidgets('the reply comes after "Sent", not over it', (t) async {
      reader(t, on: false);
      await open(t, voice: speak);
      await press(t, LogicalKeyboardKey.audioVolumeDown);
      ears.words = 'hello';
      await press(t, LogicalKeyboardKey.audioVolumeUp);
      partner.replies.add(const BlindReply(id: 'r1', text: 'Hi.'));
      await t.pump(const Duration(seconds: 5));
      await t.pump(const Duration(milliseconds: 100));
      expect(voice.last.$1, 'Sent. Working on it.');
      voice.last.$2.complete(true);
      await t.pump(const Duration(milliseconds: 100));
      expect(voice.last.$1, 'Thandi: Hi.');
    });

    testWidgets('a phone without a voice still gives the words to a reader', (t) async {
      reader(t, on: false);
      await open(t, voice: (_) async => false);
      expect(announced.single, contains('You are talking to Thandi'));
    });

    testWidgets('with a screen reader on, only that one speaks', (t) async {
      reader(t, on: true);
      await open(t, voice: speak);
      expect(voice, isEmpty);
      expect(announced.single, contains('You are talking to Thandi'));
    });

    testWidgets('on a call the phone does not talk in between', (t) async {
      reader(t, on: false);
      partner.greeting = 'Hi, Thandi here.';
      await open(t, onHangUp: () {}, voice: speak);
      await t.pump(const Duration(milliseconds: 300));
      expect(voice, isEmpty);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('without a connection it says so, and starts by itself once there is one', (t) async {
    partner.reachable = false;
    await open(t);
    expect(said.single, 'Something went wrong. Press volume down to try again.');
    await t.pump(const Duration(seconds: 25));
    expect(said, hasLength(1), reason: 'not again and again');
    partner.reachable = true;
    await t.pump(const Duration(seconds: 10));
    await t.pump(const Duration(milliseconds: 300));
    expect(said.last, contains('You are talking to Thandi'));
    expect(big(t), 'Press volume down to talk.');
    expect(partner.began, isTrue);
  });

  testWidgets('without a connection each press tries again and is answered', (t) async {
    partner.reachable = false;
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said, hasLength(2));
    expect(said.last, 'Something went wrong. Press volume down to try again.');
    partner.reachable = true;
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(said.last, contains('You are talking to Thandi'));
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    expect(big(t), 'Listening…');
  });

  testWidgets('the top line names the state, as in the render', (t) async {
    await open(t);
    String top() => t.widget<Text>(find.byKey(const ValueKey('blind.state'))).data!;
    expect(top(), 'Ready');
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    await t.pump(const Duration(seconds: 7));
    expect(top(), 'LISTENING  0:07');
    expect(find.text('Send (two buzzes)'), findsOneWidget);
  });

  testWidgets('an ask is read out and a spoken yes answers it', (t) async {
    partner.pending = const BlindAsk(id: 'c1', question: 'May I pay the R450 invoice?', choices: [
      BlindChoice(key: 'approve', label: 'Pay it', primary: true),
      BlindChoice(key: 'deny', label: 'Not now'),
    ]);
    await open(t);
    expect(said.last, contains('Thandi asks: May I pay the R450 invoice?'));
    expect(said.last, contains('Pay it, Not now'));
    expect(big(t), 'Thandi asks');
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    ears.words = 'yes please';
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    expect(partner.answered, 'approve');
    expect(said.last, 'Answered: Pay it. Working on it.');
    expect(partner.sent, isEmpty);
  });

  testWidgets('words that are not a choice are sent instead', (t) async {
    partner.pending = const BlindAsk(id: 'c1', question: 'Which day?', choices: [
      BlindChoice(key: 'mon', label: 'Monday', primary: true),
      BlindChoice(key: 'tue', label: 'Tuesday'),
    ]);
    await open(t);
    await press(t, LogicalKeyboardKey.audioVolumeDown);
    ears.words = 'ask my wife first';
    await press(t, LogicalKeyboardKey.audioVolumeUp);
    expect(partner.answered, isNull);
    expect(partner.sent.single, 'ask my wife first');
  });

  testWidgets('an ask that needs typing is left for a helper', (t) async {
    partner.pending = const BlindAsk(id: 'c1', question: 'Your card number?', needsHelper: true);
    await open(t);
    expect(said.last, 'Thandi asks: Your card number? This needs someone to help you on the screen.');
  });

  test('a short choice is only picked as a whole word; no picks the skip', () {
    const ask = BlindAsk(id: 'c1', question: 'Book it?', skipKey: 'later', choices: [
      BlindChoice(key: 'ok', label: 'OK', primary: true),
      BlindChoice(key: 'later', label: 'Later'),
      BlindChoice(key: 'no', label: 'Never'),
    ]);
    expect(pickBlindChoice(ask, 'I know the book'), isNull);
    expect(pickBlindChoice(ask, 'yeah go ahead')?.key, 'ok');
    expect(pickBlindChoice(ask, 'nope')?.key, 'later');
    expect(pickBlindChoice(ask, 'never mind')?.key, 'no');
  });

  testWidgets('on a call it greets, listens, and sends after a pause', (t) async {
    partner.greeting = 'Hi, Thandi here.';
    var hungUp = false;
    await open(t, onHangUp: () => hungUp = true);
    expect(said.first, 'Hi, Thandi here.');
    await t.pump(const Duration(milliseconds: 300));
    expect(t.widget<Text>(find.byKey(const ValueKey('call.top'))).data, startsWith('LISTENING'));
    ears.words = 'book the room';
    ears.silence!();
    await t.pump(const Duration(milliseconds: 300));
    expect(partner.sent.single, 'book the room');
    expect(hungUp, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  test('the setting keeps who blind mode talks to and says when it changes', () async {
    final s = BlindModeSetting.memory();
    var told = 0;
    s.addListener(() => told++);
    expect(s.on, isFalse);
    await s.set('b1');
    expect(s.partner, 'b1');
    await s.set(null);
    expect(s.partner, isNull);
    expect(told, 2);
  });

  testWidgets('blind mode is off unless the app switches it on', (t) async {
    expect(blindModeSwitchedOn, isFalse);
    expect(blindModeOffered, isFalse);
    final s = BlindModeSetting.memory('b1');
    await t.pumpWidget(MaterialApp(
      home: BlindModeGate(listenable: s, partner: () => s.partner, blind: (_, id) => Text('blind $id'), child: const Text('home')),
    ));
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('the gate opens on blind mode while someone is set', (t) async {
    blindModeSwitchedOn = true;
    addTearDown(() => blindModeSwitchedOn = false);
    final s = BlindModeSetting.memory();
    await t.pumpWidget(MaterialApp(
      home: BlindModeGate(listenable: s, partner: () => s.partner, blind: (_, id) => Text('blind $id'), child: const Text('home')),
    ));
    expect(find.text('home'), findsOneWidget);
    await s.set('b1');
    await t.pump();
    expect(find.text('blind b1'), findsOneWidget);
  });

  test('a language with no copy falls back to English, not the key', () {
    expect(blindText(BlindWords.askBig, ['Thandi'], (k) => AppHelpers.humanizeTrKey(k)), 'Thandi asks');
  });
}
