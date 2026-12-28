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
// The chat parts any app's chat can use (queue item 161): swipe to reply,
// the Sending / Sent / Seen mark, voice typing and reading aloud.
import 'dart:async';
import 'dart:typed_data';

import 'package:comms_sdk/comms_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ears implements BlindEars {
  bool ok = true;
  void Function(String words)? heard;
  String last = '';
  bool cancelled = false;
  @override
  Future<bool> start(void Function(String words) heard) async {
    this.heard = heard;
    return ok;
  }

  void say(String words) {
    last = words;
    heard?.call(words);
  }

  @override
  Future<String> finish() async => last;

  @override
  Future<void> cancel() async => cancelled = true;
}

Future<int> _swipe(WidgetTester t, List<Offset> moves, {Offset? from}) async {
  var replies = 0;
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChatSwipeToReply(
          onReply: () => replies++,
          buzz: (_) {},
          child: Container(key: const ValueKey('msg'), width: 240, height: 60, color: Colors.blue),
        ),
      ),
    ),
  ));
  final g = await t.startGesture(from ?? t.getCenter(find.byKey(const ValueKey('msg'))));
  for (final m in moves) {
    await g.moveBy(m);
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await t.pumpAndSettle();
  return replies;
}

void main() {
  group('ChatSwipeToReply', () {
    tearDown(() => ChatSwipeToReply.on = () => true);

    testWidgets('a swipe right past the reply point replies; the mark shows only while swiping', (t) async {
      var replies = 0;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: ChatSwipeToReply(
              onReply: () => replies++,
              buzz: (_) {},
              child: Container(key: const ValueKey('msg'), width: 240, height: 60, color: Colors.blue),
            ),
          ),
        ),
      ));
      final mark = find.byKey(const ValueKey('chat.message.swipe.mark'));
      expect(mark, findsNothing);
      final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('msg'))));
      for (var i = 0; i < 7; i++) {
        await g.moveBy(const Offset(7, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(t.widget<ChatSwipeReplyMark>(mark).ready, isFalse, reason: 'dimmed until letting go would reply');
      for (var i = 0; i < 5; i++) {
        await g.moveBy(const Offset(12, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(t.widget<ChatSwipeReplyMark>(mark).ready, isTrue, reason: 'filled once letting go replies');
      await g.up();
      await t.pumpAndSettle();
      expect(replies, 1);
      expect(mark, findsNothing, reason: 'gone once the message is back in place');
    });

    testWidgets('a short swipe, or one pulled back, does not reply', (t) async {
      expect(await _swipe(t, [for (var i = 0; i < 6; i++) const Offset(12, 0), for (var i = 0; i < 4; i++) const Offset(-12, 0)]), 0);
    });

    testWidgets('a left swipe does not reply', (t) async {
      expect(await _swipe(t, [for (var i = 0; i < 10; i++) const Offset(-12, 0)]), 0);
    });

    testWidgets('a drag from the screen edge is left to back navigation', (t) async {
      await t.binding.setSurfaceSize(const Size(240, 400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      expect(await _swipe(t, [for (var i = 0; i < 8; i++) const Offset(12, 0)], from: const Offset(8, 200)), 0);
    });

    testWidgets('buzzes once when passing the reply point', (t) async {
      var buzzes = 0;
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: ChatSwipeToReply(onReply: () {}, buzz: (_) => buzzes++, child: const SizedBox(key: ValueKey('msg'), width: 240, height: 60)),
        ),
      ));
      final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('msg'))));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(10, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await t.pumpAndSettle();
      expect(buzzes, 1);
    });

    testWidgets('off on a computer and for a message with no reply', (t) async {
      ChatSwipeToReply.on = () => false;
      await t.pumpWidget(MaterialApp(home: ChatSwipeToReply(onReply: () {}, child: const SizedBox())));
      expect(find.byKey(const ValueKey('chat.message.swipe')), findsNothing);
      ChatSwipeToReply.on = () => true;
      await t.pumpWidget(const MaterialApp(home: ChatSwipeToReply(onReply: null, child: SizedBox())));
      expect(find.byKey(const ValueKey('chat.message.swipe')), findsNothing);
    });
  });

  group('ChatReachedMark', () {
    testWidgets('a white dot and the word, fainter while sending', (t) async {
      await t.pumpWidget(const MaterialApp(home: Center(child: ChatReachedMark(state: ChatReached.sent, word: 'Sent'))));
      expect(find.byKey(const ValueKey('chat.reached.sent')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat.reached.dot')), findsOneWidget);
      Opacity dot() => t.widget<Opacity>(find.ancestor(of: find.byKey(const ValueKey('chat.reached.dot')), matching: find.byType(Opacity)).first);
      expect(dot().opacity, 1);
      await t.pumpWidget(const MaterialApp(home: Center(child: ChatReachedMark(state: ChatReached.sending, word: 'Sending'))));
      expect(dot().opacity, lessThan(1));
    });
  });

  group('ChatDictation', () {
    test('the words go after what was typed, and stopping keeps them', () async {
      final text = TextEditingController(text: 'Hello');
      final ears = _Ears();
      final d = ChatDictation(text, ears: () => ears);
      expect(d.empty, isFalse);
      expect(await d.toggle(), isTrue);
      expect(d.listening, isTrue);
      ears.say('there friend');
      expect(text.text, 'Hello there friend');
      expect(await d.toggle(), isTrue);
      expect(d.listening, isFalse);
      expect(text.text, 'Hello there friend');
      d.dispose();
    });

    test('cancel puts the line back as it was', () async {
      final text = TextEditingController(text: 'Hi');
      final ears = _Ears();
      final d = ChatDictation(text, ears: () => ears);
      await d.toggle();
      ears.say('more words');
      await d.cancel();
      expect(ears.cancelled, isTrue);
      expect(d.listening, isFalse);
      expect(text.text, 'Hi');
      d.dispose();
    });

    test('says so when the phone cannot listen', () async {
      final ears = _Ears()..ok = false;
      final d = ChatDictation(TextEditingController(), ears: () => ears);
      expect(await d.toggle(), isFalse);
      expect(d.listening, isFalse);
      d.dispose();
    });

    test('empty follows the line', () {
      final text = TextEditingController();
      final d = ChatDictation(text, ears: _Ears.new);
      var told = 0;
      d.addListener(() => told++);
      expect(d.empty, isTrue);
      text.text = 'a';
      expect(d.empty, isFalse);
      text.text = 'ab';
      expect(told, 1, reason: 'only a change between empty and not tells');
      d.dispose();
    });
  });

  group('ChatReadAloud', () {
    final played = <String>[];
    setUp(() {
      played.clear();
      ChatReadAloud.player = (sound) async => played.add(String.fromCharCodes(sound));
    });
    tearDown(() {
      ChatReadAloud.player = null;
      ChatReadAloud.alsoStop = null;
    });

    Future<bool> read(String id, [List<String>? parts = const ['First part.', 'Second part.']]) =>
        ChatReadAloud.instance.read(id, pieces: () async => parts, sound: (p) async => Uint8List.fromList(p.codeUnits));

    test('reads piece by piece and ends', () async {
      expect(await read('m1'), isTrue);
      expect(played, ['First part.', 'Second part.']);
      expect(ChatReadAloud.instance.speaking.value, isNull);
    });

    test('says so when there is no voice', () async {
      expect(await read('m1', null), isFalse);
      expect(played, isEmpty);
    });

    test('stopping ends it before the next piece, and stops the app\'s other voice', () async {
      final r = ChatReadAloud.instance;
      var also = 0;
      ChatReadAloud.alsoStop = () async => also++;
      ChatReadAloud.player = (sound) async {
        played.add(String.fromCharCodes(sound));
        await r.stop();
      };
      await read('m1');
      expect(played, ['First part.']);
      expect(r.speaking.value, isNull);
      expect(also, greaterThan(0));
    });

    test('progress counts the pieces read, and the message shows as speaking meanwhile', () async {
      final r = ChatReadAloud.instance;
      final seen = <(double, String?)>[];
      ChatReadAloud.player = (sound) async => seen.add((r.progress.value, r.speaking.value));
      await read('m7');
      expect(seen, [(0.0, 'm7'), (0.5, 'm7')]);
      expect(r.progress.value, 1);
    });

    test('speed steps 1x, 1.25x, 1.5x, 2x and back to 1x', () async {
      final r = ChatReadAloud.instance;
      r.rate.value = 1;
      final steps = <double>[];
      for (var i = 0; i < 4; i++) {
        await r.nextRate();
        steps.add(r.rate.value);
      }
      expect(steps, [1.25, 1.5, 2.0, 1.0]);
    });
  });
}
