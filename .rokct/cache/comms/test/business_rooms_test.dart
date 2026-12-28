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
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rooms with other businesses (agent queue item 299), as the owner of a wholesaler sees them, against a made-up Pulsar
/// that keeps the room as the real one does.
class _Pulsar {
  final calls = <(String, Map<String, dynamic>)>[];
  Object? refuse;
  bool open = false, ended = false, draft = false;
  String status = 'Waiting';
  String? answer;

  Map<String, dynamic> get _question => {
        'name': 'q1', 'kind': 'question', 'by': 'Zanele Khosa', 'at': '2026-12-23 07:12:00', 'topic': 'price', 'what': 'Maize meal, 10 kg', //
        'many': '50 bags', 'needed': '2027-01-05', 'status': status, 'ours': false,
      };
  Map<String, dynamic> get _draft => {'text': 'R112.00 a bag.', 'note': 'From your price list: R118.00.', 'stick': 'b1', 'words': 'mark'};
  Map<String, dynamic> get _room => {
        'room': 'r1', 'with': 'Sunny Spaza', 'person': 'Zanele Khosa', 'status': ended ? 'Ended' : 'Open', 'they_share': ['price', 'delivery'], //
        'we_share': ['price'], 'stick': 'b1', 'they_can_answer': !ended,
      };

  Map<String, dynamic> get _list => {
        'confirm_email': false,
        'rooms': [
          if (open)
            {..._room, 'waiting': status == 'Waiting' ? 1 : 0, 'last': {'kind': answer == null ? 'question' : 'answer', 'topic': 'price', 'ours': answer != null}},
        ],
        'sent': [
          {'room': 's1', 'to': 'orders@freshfarm.test', 'status': 'Invited', 'until': '2027-01-06 08:00:00'},
          {'room': 's2', 'to': 'no@farm.test', 'status': 'Declined', 'until': '2027-01-06 08:00:00'},
        ],
        'received': [
          if (!open) {'room': 'r1', 'from': 'Sunny Spaza', 'by': 'Zanele Khosa', 'email': 'zanele@sunny.test', 'shares': ['price', 'delivery']},
        ],
        'to_read': [
          if (open && draft && status == 'Waiting') {..._question, ..._draft, 'question': 'q1', 'room': 'r1', 'with': 'Sunny Spaza'},
        ],
      };

  Future<dynamic> call(String cmd, Map<String, dynamic> p) async {
    calls.add((cmd, p));
    if (refuse != null) throw refuse!;
    switch (cmd) {
      case 'api.rooms.answer_invitation':
        open = p['yes'] == 1;
      case 'api.rooms.answer':
        answer = '${p['text'] ?? _draft['text']}';
        status = 'Answered';
      case 'api.rooms.skip':
        status = 'Not answered';
        return {'message': {'skipped': true}};
      case 'api.rooms.end':
        ended = true;
    }
    if (const {'list', 'invite', 'take_back', 'answer_invitation'}.contains(cmd.split('.').last)) return {'message': _list};
    return {
      'message': {
        ..._room,
        'lines': [
          {'name': 'a', 'kind': 'accepted', 'by': 'Themba Khumalo', 'at': '2026-12-22 09:00:00', 'ours': true},
          _question,
          if (answer != null)
            {'name': 'x', 'kind': 'answer', 'by': 'Themba Khumalo', 'at': '2026-12-23 07:40:00', 'question': 'q1', 'text': answer, 'stick': 'Bongani', 'ours': true},
          if (ended) {'name': 'e', 'kind': 'ended', 'by': 'Themba Khumalo', 'at': '2026-12-23 08:00:00', 'ours': true},
        ],
        'drafts': {if (draft && status == 'Waiting') 'q1': _draft},
      }
    };
  }

  Map<String, dynamic>? sent(String cmd) => [for (final (c, p) in calls) if (c == 'api.rooms.$cmd') p].lastOrNull;
}

void main() {
  late _Pulsar pulsar;
  setUp(() {
    pulsar = _Pulsar();
    BundledTranslations.register('en', kCommsEnTranslations);
  });

  final dress = RoomsDress(sticks: () async => const [RoomStick('b1', 'Bongani'), RoomStick('b2', 'Sipho')]);

  Future<void> show(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(800, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(ScreenUtilInit(
        designSize: const Size(400, 1600), builder: (_, __) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)))));
    await t.pumpAndSettle();
  }

  Future<void> list(WidgetTester t, {ValueChanged<BusinessRoom>? onOpen}) =>
      show(t, BusinessRoomsView(repository: BusinessRoomsRepository(pulsar.call), dress: dress, onOpen: onOpen ?? (_) {}));
  Future<void> room(WidgetTester t) => show(t, BusinessRoomView('r1', repository: BusinessRoomsRepository(pulsar.call), dress: dress));

  Finder key(String k) => find.byKey(ValueKey('rooms.$k'));
  Future<void> tap(WidgetTester t, String k) async {
    await t.ensureVisible(key(k));
    await t.tap(key(k));
    await t.pumpAndSettle();
  }

  testWidgets('an invitation says who asks and what they share, and opens only with a yes', (t) async {
    await list(t);
    expect(find.text('Wants to work with you'), findsOneWidget);
    await tap(t, 'received.r1');
    expect(find.text('Sunny Spaza wants to work with you'), findsOneWidget);
    expect(find.text('From Zanele Khosa, zanele@sunny.test. You may ask them about prices and delivery times. Pick what they may ask you.'), findsOneWidget);
    expect(find.text('Bongani'), findsOneWidget); // the first Stick is suggested
    await tap(t, 'share.delivery');
    await tap(t, 'share.stock');
    expect(pulsar.sent('answer_invitation'), isNull);
    await tap(t, 'accept');
    expect(pulsar.sent('answer_invitation'), {'room': 'r1', 'yes': 1, 'stick': 'b1', 'shares': ['price', 'stock']});
    expect(find.text('Asks you about a price'), findsOneWidget);
  });

  testWidgets('no, thank you', (t) async {
    await list(t);
    await tap(t, 'received.r1');
    await tap(t, 'decline');
    expect(pulsar.sent('answer_invitation'), {'room': 'r1', 'yes': 0});
  });

  testWidgets('inviting: an address, something they may ask, and who writes', (t) async {
    await list(t);
    await tap(t, 'invite');
    await tap(t, 'invite.send'); // no address yet
    expect(pulsar.sent('invite'), isNull);
    await t.enterText(key('invite.email'), ' themba@khumalo.test ');
    await tap(t, 'stick.change');
    await tap(t, 'stick.none');
    expect(find.text('I answer myself'), findsOneWidget);
    await tap(t, 'invite.send');
    expect(pulsar.sent('invite'), {'email': 'themba@khumalo.test', 'stick': null, 'shares': ['price', 'delivery']});
  });

  testWidgets('a refusal stays in the sheet with its reason', (t) async {
    await list(t);
    await tap(t, 'invite');
    await t.enterText(key('invite.email'), 'themba@khumalo.test');
    await t.pump();
    pulsar.refuse = 'You invited them already.';
    await tap(t, 'invite.send');
    expect(key('problem'), findsOneWidget);
    expect(key('invite.email'), findsOneWidget);
  });

  testWidgets('sent invitations: only one that waits can be taken back', (t) async {
    await list(t);
    expect(find.text("Hasn't answered. It stops on 6 January."), findsOneWidget);
    expect(find.text('Said no'), findsOneWidget);
    expect(key('take_back.s2'), findsNothing);
    await tap(t, 'take_back.s1');
    expect(pulsar.sent('take_back'), {'room': 's1'});
  });

  testWidgets('a room opens', (t) async {
    pulsar.open = true;
    final opened = <String>[];
    await list(t, onOpen: (r) => opened.add(r.id));
    await tap(t, 'room.r1');
    expect(opened, ['r1']);
  });

  testWidgets('the Stick\'s answer goes only with the owner\'s yes to those words', (t) async {
    pulsar
      ..open = true
      ..draft = true;
    await room(t);
    expect(find.text('Send this answer to Sunny Spaza?'), findsOneWidget);
    expect(find.text('They asked for a price: Maize meal, 10 kg, 50 bags, by 5 January'), findsOneWidget);
    expect(find.text('From your price list: R118.00.'), findsOneWidget);
    expect(pulsar.sent('answer'), isNull);
    await tap(t, 'draft.send');
    expect(pulsar.sent('answer'), {'question': 'q1', 'words': 'mark'});
    expect(key('draft'), findsNothing);
    expect(find.textContaining('Written by Bongani, sent by Themba Khumalo'), findsOneWidget);
  });

  testWidgets('the owner changes the words, or writes them without a Stick', (t) async {
    pulsar
      ..open = true
      ..draft = true;
    await room(t);
    await tap(t, 'answer.write');
    expect(find.widgetWithText(TextField, 'R112.00 a bag.'), findsOneWidget);
    await t.enterText(key('answer.text'), 'R110 a bag.');
    await t.pump();
    await tap(t, 'answer.send');
    expect(pulsar.sent('answer'), {'question': 'q1', 'text': 'R110 a bag.'});
  });

  testWidgets('without a draft there is nothing to send, only to write; leaving it asks first', (t) async {
    pulsar.open = true;
    await room(t);
    expect(key('draft.send'), findsNothing);
    expect(find.text('Write the answer'), findsOneWidget);
    await tap(t, 'answer.skip');
    expect(pulsar.sent('skip'), isNull);
    await tap(t, 'sure');
    expect(pulsar.sent('skip'), {'question': 'q1'});
    expect(find.text('No answer to this one.'), findsOneWidget);
  });

  testWidgets('asking: only what they share, in short fields', (t) async {
    pulsar.open = true;
    await room(t);
    await tap(t, 'ask');
    expect(key('ask.topic.stock'), findsNothing);
    await tap(t, 'ask.topic.delivery');
    await t.enterText(key('ask.what'), 'Maize meal, 10 kg');
    await t.enterText(key('ask.many'), '50 bags');
    await t.pump();
    await tap(t, 'ask.send');
    expect(pulsar.sent('ask'), {'room': 'r1', 'topic': 'delivery', 'what': 'Maize meal, 10 kg', 'many': '50 bags'});
  });

  testWidgets('what they may ask can change, and ending it asks first and closes everything', (t) async {
    pulsar
      ..open = true
      ..draft = true;
    await room(t);
    await tap(t, 'shares');
    await tap(t, 'share.stock');
    await tap(t, 'shares.save');
    expect(pulsar.sent('change'), {'room': 'r1', 'stick': 'b1', 'shares': ['price', 'stock']});
    await tap(t, 'end');
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(pulsar.sent('end'), isNull);
    await tap(t, 'end');
    await tap(t, 'sure');
    expect(pulsar.sent('end'), {'room': 'r1'});
    for (final gone in ['ask', 'shares', 'end', 'draft.send']) {
      expect(key(gone), findsNothing);
    }
    expect(find.textContaining('Themba Khumalo ended this'), findsOneWidget);
  });

  testWidgets('a refusal of the whole page says why, with no spinner', (t) async {
    pulsar.refuse = 'Only the owner of the business can do this.';
    await list(t);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('Only the owner of the business can do this.'), findsOneWidget);
    pulsar.refuse = null;
    await tap(t, 'again');
    expect(key('invite'), findsOneWidget);
  });

  testWidgets('a refusal is in plain words, never the text of the exception (Ray 2026-12-28)', (t) async {
    final o = RequestOptions(path: '/api');
    DioException no(Object? data) =>
        DioException(requestOptions: o, type: DioExceptionType.badResponse, response: Response(requestOptions: o, statusCode: 403, data: data));
    pulsar.refuse = no({'error': 'You do not manage that space.'});
    await list(t);
    expect(find.textContaining('You do not manage that space.'), findsOneWidget);
    pulsar.refuse = no(null);
    await tap(t, 'again');
    expect(key('again'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.textContaining('403'), findsNothing);
  });

  test('every word is there in English and Afrikaans', () {
    final en = kCommsEnTranslations.keys.where((k) => k.startsWith('rooms_')).toSet();
    expect(en.length, greaterThan(60));
    expect(kCommsAfTranslations.keys.where((k) => k.startsWith('rooms_')).toSet(), en);
  });
}
