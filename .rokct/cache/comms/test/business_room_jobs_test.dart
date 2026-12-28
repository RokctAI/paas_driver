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

import 'dart:convert';
import 'dart:typed_data';

import 'package:base_sdk/base_sdk.dart';
import 'package:comms_sdk/comms_sdk.dart';
import 'package:comms_sdk/src/translations/comms_en_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// Jobs between two businesses of one owner (agent queue item 1004) and a time to meet, against a made-up Pulsar that keeps
/// one job, or one question about meeting, as the real one does.
class _Pulsar {
  final calls = <(String, Map<String, dynamic>)>[];

  /// [ours]: this business asked. [meeting]: a room with somebody else's business instead.
  final bool ours, meeting;

  /// What came along with the job, and with the chief of staff's brief.
  final List<Map<String, dynamic>> files;
  bool open, brief, takesFiles = true;
  String? status;
  final said = <Map<String, dynamic>>[];
  _Pulsar({this.ours = true, this.meeting = false, this.open = true, this.brief = false, this.status, this.files = const []});

  static const _times = [
    {'at': '2026-12-28T08:00+00:00', 'wall': '2026-12-28 10:00'},
    {'at': '2026-12-28T08:30+00:00', 'wall': '2026-12-28 10:30'},
    {'at': '2026-12-29T08:00+00:00', 'wall': '2026-12-29 10:00'},
    {'at': '2026-12-29T08:30+00:00', 'wall': '2026-12-29 10:30'},
  ];
  Map<String, dynamic> get _room => {
        'room': 'r1', 'own': !meeting, 'with': meeting ? 'Sunny Spaza' : 'Cortex Agency', 'person': 'Thabo Nkosi', 'status': 'Open', //
        'they_share': meeting ? ['price', 'meeting'] : [], 'we_share': meeting ? ['meeting'] : [], 'they_can_answer': true,
      };
  List<Map<String, dynamic>> get _briefs => [
        if (brief) {'draft': 'd1', 'room': 'r1', 'with': 'Cortex Agency', 'stick': 'b1', 'title': 'Posts for the opening', 'text': 'Three posts.', 'needed': '2026-12-30', 'words': 'mark', 'files': files},
      ];

  Future<dynamic> call(String cmd, Map<String, dynamic> p) async {
    calls.add((cmd, p));
    final what = cmd.split('.').last;
    void line(String kind, bool mine, [String text = '']) =>
        said.add({'name': 'l${said.length}', 'kind': kind, 'by': 'Thabo Nkosi', 'at': '2026-12-25 08:00:00', 'job': 'j1', 'text': text, 'ours': mine});
    if (what == 'add_file') return {'message': {'file': 'f${calls.length}', 'name': p['name'], 'size': 2048, 'type': 'application/pdf'}};
    if (what == 'open_file') return {'message': {'name': 'logo.png', 'type': 'image/png', 'data': base64Encode(utf8.encode('a picture'))}};
    switch (what) {
      case 'open_own':
        open = true;
      case 'send_job':
        status = 'Being done';
        if (p['draft'] != null) brief = false;
      case 'drop_brief':
        brief = false;
      case 'send_work':
        status = 'Sent back';
        line('work', true, '${p['text']}');
      case 'change_job':
        status = 'Being done';
        line('change', true, '${p['text']}');
      case 'job_done':
        status = 'Done';
        line('done', true);
      case 'stop_job':
        status = 'Stopped';
        line('stopped', true);
    }
    if (what == 'list' || what == 'drop_brief') {
      return {
        'message': {
          'own': [
            if (!open) {'business': 'cortex', 'name': 'Cortex Agency'},
          ],
          'rooms': [
            if (open) {..._room, 'waiting': ours && status == 'Sent back' ? 1 : 0, 'last': {'kind': status == null ? 'accepted' : 'job', 'ours': ours}},
          ],
          'briefs': _briefs, 'sent': [], 'received': [], 'to_read': [],
        }
      };
    }
    return {
      'message': {
        ..._room,
        'briefs': _briefs,
        'drafts': {},
        'takes_files': takesFiles,
        'lines': [
          if (meeting) ...said,
          if (status != null)
            {'name': 'j1', 'kind': 'job', 'by': 'Thabo Nkosi', 'at': '2026-12-25 07:00:00', 'title': 'Posts for the opening', 'text': 'Three posts.', 'needed': '2026-12-30', 'status': status, 'stick': 'Aster', 'ours': ours, 'files': files},
          if (!meeting) ...said,
        ],
      }
    };
  }

  Map<String, dynamic>? sent(String cmd) => [for (final (c, p) in calls) if (c == 'api.rooms.$cmd') p].lastOrNull;
}

void main() {
  setUp(() => BundledTranslations.register('en', kCommsEnTranslations));

  Future<void> show(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(800, 4400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(ScreenUtilInit(
        designSize: const Size(400, 2200), builder: (_, __) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)))));
    await t.pumpAndSettle();
  }

  Future<void> list(WidgetTester t, _Pulsar p, {ValueChanged<BusinessRoom>? onOpen}) =>
      show(t, BusinessRoomsView(repository: BusinessRoomsRepository(p.call), onOpen: onOpen ?? (_) {}));
  Future<void> room(WidgetTester t, _Pulsar p, [RoomsDress dress = const RoomsDress()]) =>
      show(t, BusinessRoomView('r1', repository: BusinessRoomsRepository(p.call), dress: dress));
  Finder key(String k) => find.byKey(ValueKey('rooms.$k'));
  Future<void> tap(WidgetTester t, String k) async {
    await t.ensureVisible(key(k));
    await t.tap(key(k));
    await t.pumpAndSettle();
  }

  testWidgets('another business of the same owner opens with one press', (t) async {
    final p = _Pulsar(open: false), opened = <String>[];
    await list(t, p, onOpen: (r) => opened.add(r.name));
    expect(find.text('YOUR BUSINESSES'), findsOneWidget);
    expect(find.text('Closed. Nothing is shared.'), findsOneWidget);
    expect(find.textContaining('It shares nothing by itself: only a brief you send goes over'), findsOneWidget);
    await tap(t, 'own.open.cortex');
    expect(p.sent('open_own'), {'which': 'cortex'});
    expect(opened, ['Cortex Agency']);
    expect(key('own.cortex'), findsNothing);
    expect(key('room.r1'), findsOneWidget);
  });

  testWidgets('it closes again, after one question', (t) async {
    final p = _Pulsar();
    await room(t, p);
    expect(find.text('Close this again'), findsOneWidget);
    expect(find.text('End this'), findsNothing);
    await tap(t, 'end');
    expect(find.text('Close this with Cortex Agency?'), findsOneWidget);
    await t.tap(find.text('Keep it'));
    await t.pumpAndSettle();
    expect(p.sent('end'), isNull);
    await tap(t, 'end');
    await tap(t, 'sure');
    expect(p.sent('end'), {'room': 'r1'});
  });

  testWidgets('an owner of one business sees no such part', (t) async {
    await list(t, _Pulsar(meeting: true));
    expect(find.text('YOUR BUSINESSES'), findsNothing);
    expect(find.text('SUPPLIERS AND CUSTOMERS'), findsNothing);
  });

  testWidgets('a brief the chief of staff wrote goes only with the owner\'s yes to those words', (t) async {
    final p = _Pulsar(brief: true), opened = <String>[];
    await list(t, p, onOpen: (r) => opened.add(r.id));
    expect(find.text('A brief for Cortex Agency, for you to read'), findsOneWidget);
    await tap(t, 'brief.d1');
    expect(opened, ['r1']);
    await room(t, p);
    expect(find.text('Send this brief to Cortex Agency?'), findsOneWidget);
    expect(find.text('Posts for the opening, by 30 December'), findsOneWidget);
    expect(p.sent('send_job'), isNull);
    await tap(t, 'brief.send');
    expect(p.sent('send_job'), {'draft': 'd1', 'words': 'mark'});
    expect(key('brief.d1'), findsNothing);
    expect(find.text('Being done, by 30 December'), findsOneWidget);
    expect(find.text('Cortex Agency is working on it.'), findsOneWidget);
  });

  testWidgets('the owner changes that brief: their words go, and the draft with them', (t) async {
    final p = _Pulsar(brief: true);
    await room(t, p);
    await tap(t, 'brief.change');
    await t.enterText(key('job.text'), 'Four posts.');
    await t.pump();
    await tap(t, 'job.send');
    expect(p.sent('send_job'), {'room': 'r1', 'title': 'Posts for the opening', 'text': 'Four posts.', 'needed': '2026-12-30'});
    expect(p.sent('drop_brief'), {'draft': 'd1'});
    expect(key('brief.d1'), findsNothing);
  });

  testWidgets('dropping it asks first and sends nothing', (t) async {
    final p = _Pulsar(brief: true);
    await room(t, p);
    await tap(t, 'brief.drop');
    expect(p.sent('drop_brief'), isNull);
    await tap(t, 'sure');
    expect(p.sent('drop_brief'), {'draft': 'd1'});
    expect(p.sent('send_job'), isNull);
    expect(key('brief.d1'), findsNothing);
  });

  testWidgets('a brief in the owner\'s own words needs a title and what should be done', (t) async {
    final p = _Pulsar();
    await room(t, p);
    expect(find.textContaining('No jobs yet'), findsOneWidget);
    await tap(t, 'job.give');
    await t.enterText(key('job.title'), 'A page about Maths');
    await t.pump();
    await tap(t, 'job.send');
    expect(p.sent('send_job'), isNull);
    await t.enterText(key('job.text'), 'One page.');
    await t.pump();
    await tap(t, 'job.send');
    expect(p.sent('send_job'), {'room': 'r1', 'title': 'A page about Maths', 'text': 'One page.'});
  });

  testWidgets('work that came back: ask for a change, then say yes', (t) async {
    final p = _Pulsar(status: 'Sent back')..said.add({'name': 'w', 'kind': 'work', 'by': 'Thabo Nkosi', 'at': '2026-12-25 07:30:00', 'job': 'j1', 'text': 'Post one.', 'stick': 'Kabelo', 'ours': false});
    await list(t, p);
    expect(find.text('Work came back for you to read'), findsOneWidget);
    await room(t, p);
    expect(find.text('For you to read, by 30 December'), findsOneWidget);
    expect(find.text('Post one.'), findsOneWidget);
    expect(find.textContaining('Kabelo, '), findsOneWidget); // nobody pressed for it
    await tap(t, 'job.change.j1');
    await t.enterText(key('job.change.text'), 'Name the subject.');
    await t.pump();
    await tap(t, 'job.change.send');
    expect(p.sent('change_job'), {'job': 'j1', 'text': 'Name the subject.'});
    expect(key('job.yes.j1'), findsNothing); // nothing new to say yes to
  });

  testWidgets('a yes finishes the job and folds it up', (t) async {
    final p = _Pulsar(status: 'Sent back');
    await room(t, p);
    await tap(t, 'job.yes.j1');
    expect(p.sent('job_done'), {'job': 'j1'});
    expect(find.text('Done, by 30 December'), findsOneWidget);
    expect(find.text('Three posts.'), findsNothing);
    await tap(t, 'job.j1');
    expect(find.text('Three posts.'), findsOneWidget);
    expect(key('job.stop.j1'), findsNothing);
  });

  testWidgets('the business that does the job: send the work by hand, or stop it, and never say yes', (t) async {
    final p = _Pulsar(ours: false, status: 'Being done');
    await room(t, p);
    expect(find.text('Brief from Cortex Agency'), findsOneWidget);
    expect(key('job.yes.j1'), findsNothing);
    await tap(t, 'job.write.j1');
    await t.enterText(key('job.work.text'), 'Post one.');
    await t.pump();
    await tap(t, 'job.work.send');
    expect(p.sent('send_work'), {'job': 'j1', 'text': 'Post one.'});
    expect(find.text('They are reading it.'), findsOneWidget);
    await tap(t, 'job.stop.j1');
    expect(p.sent('stop_job'), isNull);
    await tap(t, 'sure');
    expect(p.sent('stop_job'), {'job': 'j1'});
  });

  testWidgets('asking to meet: how long, and not before a day', (t) async {
    final p = _Pulsar(meeting: true);
    await room(t, p);
    await tap(t, 'ask');
    expect(key('ask.minutes.45'), findsNothing);
    await tap(t, 'ask.topic.meeting');
    expect(key('ask.many'), findsNothing);
    await tap(t, 'ask.minutes.45');
    await t.enterText(key('ask.what'), 'The new price list');
    await t.pump();
    await tap(t, 'ask.send');
    expect(p.sent('ask'), {'room': 'r1', 'topic': 'meeting', 'what': 'The new price list', 'many': '45'});
  });

  testWidgets('somebody wants to meet: up to three of the free times go, and no more', (t) async {
    final p = _Pulsar(meeting: true)
      ..said.add({'name': 'q', 'kind': 'question', 'topic': 'meeting', 'what': 'The new price list', 'many': '45', 'needed': '2026-12-28', 'status': 'Waiting', 'by': 'Zanele', 'at': '2026-12-25 07:00:00', 'ours': false, 'free': _Pulsar._times});
    await room(t, p);
    expect(find.text('When can you meet Sunny Spaza?'), findsOneWidget);
    expect(find.text('The new price list, 45 minutes, from 28 December'), findsOneWidget);
    await tap(t, 'free.2026-12-29T08:30+00:00'); // a fourth one stays out
    await tap(t, 'free.2026-12-28T08:00+00:00');
    await tap(t, 'times.send');
    expect(p.sent('offer_times'), {'question': 'q', 'times': ['2026-12-28T08:30+00:00', '2026-12-29T08:00+00:00']});
  });

  testWidgets('their times: one is picked, then it is set', (t) async {
    final line = {'name': 't', 'kind': 'times', 'by': 'Zanele', 'at': '2026-12-25 07:00:00', 'ours': false, 'times': _Pulsar._times.take(2).toList(), 'taken': ''};
    final p = _Pulsar(meeting: true)..said.add(line);
    await room(t, p);
    expect(find.text('Sunny Spaza can meet'), findsOneWidget);
    await tap(t, 'times.take');
    expect(p.sent('take_time'), isNull);
    await tap(t, 'pick.2026-12-28T08:30+00:00');
    line['taken'] = '2026-12-28T08:30+00:00';
    p.said.add({'name': 'm', 'kind': 'meeting', 'by': 'Thabo Nkosi', 'at': '2026-12-25 08:00:00', 'ours': true, 'times': [_Pulsar._times[1]]});
    await tap(t, 'times.take');
    expect(p.sent('take_time'), {'line': 't', 'at': '2026-12-28T08:30+00:00'});
    expect(find.text('You meet on 28 December 10:30'), findsOneWidget);
    expect(key('times.take'), findsNothing);
  });

  const logo = {'file': 'f0', 'name': 'logo.png', 'size': 1572864, 'type': 'image/png'};

  testWidgets('a file that came along shows with its size, and opens on a tap', (t) async {
    final p = _Pulsar(status: 'Being done', files: const [logo]), opened = <String, Future<Uint8List>>{};
    await room(t, p, RoomsDress(openFile: (_, name, bytes) => opened[name] = bytes));
    expect(find.text('logo.png'), findsOneWidget);
    expect(find.text('1.5 MB'), findsOneWidget);
    await tap(t, 'file.f0');
    expect(utf8.decode((await opened['logo.png'])!), 'a picture');
    expect(p.sent('open_file'), {'line': 'j1', 'file': 'f0'});
  });

  testWidgets('files go along with work, and one can be taken off', (t) async {
    final p = _Pulsar(ours: false, status: 'Being done');
    var n = 0;
    await room(t, p, RoomsDress(pickFile: () async => (name: 'poster ${++n}.pdf', bytes: utf8.encode('page'))));
    await tap(t, 'job.write.j1');
    await t.enterText(key('job.work.text'), 'The poster.');
    await tap(t, 'file.add');
    await tap(t, 'file.add');
    expect(p.sent('add_file'), {'name': 'poster 2.pdf', 'data': base64Encode(utf8.encode('page'))});
    final ids = [for (final (i, (c, _)) in p.calls.indexed) if (c.endsWith('add_file')) 'f${i + 1}'];
    await tap(t, 'file.off.${ids.first}');
    expect(find.text('poster 1.pdf'), findsNothing);
    await tap(t, 'job.work.send');
    expect(p.sent('send_work'), {'job': 'j1', 'text': 'The poster.', 'files': [ids.last]});
  });

  testWidgets('on a server without files there is no button for one', (t) async {
    final p = _Pulsar()..takesFiles = false;
    await room(t, p, RoomsDress(pickFile: () async => null));
    await tap(t, 'job.give');
    expect(key('job.title'), findsOneWidget);
    expect(key('file.add'), findsNothing);
  });

  testWidgets('a file over 7 MB never leaves the phone', (t) async {
    final p = _Pulsar();
    await room(t, p, RoomsDress(pickFile: () async => (name: 'film.pdf', bytes: Uint8List(7 * 1024 * 1024 + 1))));
    await tap(t, 'job.give');
    await tap(t, 'file.add');
    expect(find.text('Keep each file under 7 MB.'), findsOneWidget);
    expect(p.sent('add_file'), isNull);
  });

  testWidgets("the chief of staff's brief shows its files, and a changed one takes them along", (t) async {
    final p = _Pulsar(brief: true, files: const [logo]);
    await room(t, p);
    expect(find.text('logo.png'), findsOneWidget);
    await tap(t, 'brief.change');
    expect(key('file.add'), findsNothing); // an app that can't pick a file has no button for it
    await t.enterText(key('job.text'), 'Two posts.');
    await t.pumpAndSettle();
    await tap(t, 'job.send');
    expect(p.sent('send_job')!['files'], ['f0']);
  });
}
