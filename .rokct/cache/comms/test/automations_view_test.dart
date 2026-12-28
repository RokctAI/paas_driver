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
import 'package:comms_sdk/src/common/presentation/automations/automation_words.dart';
import 'package:comms_sdk/src/translations/comms_af_translations.dart';
import 'package:comms_sdk/src/translations/comms_en_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// The automations page (agent queue item 468) against a made-up Pulsar that
/// keeps the switches as the real one does.
class FakePulsar {
  final calls = <(String, Map<String, dynamic>)>[];
  bool owner = true;
  Object? refuse;
  final items = [
    {
      'key': 'made', 'group': 'Bookings', 'title': 'Booking made', 'when': 'As soon as it is made', 'on': false, 'approved': false,
      'subject': 'Your booking on {day}', 'message': 'Hi {name},\n\nSee you.\n\n{business}', 'days': null, 'sent': 0,
      'blanks': [
        {'word': 'business', 'label': 'Business name', 'sample': 'Acme'},
        {'word': 'name', 'label': 'Customer name', 'sample': 'Thandi'},
        {'word': 'day', 'label': 'Day', 'sample': 'Friday 8 January'},
      ],
    },
    {
      'key': 'due', 'group': 'Invoices', 'title': 'Before it is due', 'when': '{days} days before', 'on': false, 'approved': true,
      'subject': 'S', 'message': 'M', 'days': 3, 'fewest_days': 1, 'most_days': 4, 'sent': 12, 'blanks': <dynamic>[],
    },
  ];
  bool stopped = false;

  Future<dynamic> call(String cmd, Map<String, dynamic> p) async {
    calls.add((cmd, p));
    if (refuse != null) throw refuse!;
    Map item() => items.firstWhere((i) => i['key'] == p['key']);
    switch (cmd) {
      case 'api.automations.switch_on':
        item()['on'] = true;
        item()['approved'] = true;
        for (final k in ['subject', 'message', 'days']) {
          if (p[k] != null) item()[k] = p[k];
        }
      case 'api.automations.switch_off':
        item()['on'] = false;
      case 'api.automations.stop_for':
        stopped = p['on'] == 1;
        return {'message': {'stopped': stopped}};
      case 'api.automations.sent':
        return {'message': {'total': 2, 'messages': [
          {'title': 'Booking made', 'recipient': 'thandi@example.com', 'subject': 'Your booking', 'message': 'Hi Thandi', 'status': 'Sent',
            'at': '2026-12-22 09:00:00', 'sent_at': '2026-12-22 09:01:00', 'stopped': stopped},
          {'title': 'Before it is due', 'recipient': 'sipho@example.com', 'subject': 'S', 'message': 'M', 'status': 'Not sent',
            'reason': 'It is paid.', 'at': '2026-12-21 09:00:00', 'stopped': false},
        ]}};
    }
    return {'message': {'automations': items, 'may_change': owner, 'sender': 'Acme', 'answers_to': 'hello@acme.co'}};
  }
}

/// The app's text sizes come from flutter_screenutil, as on a phone.
Widget _sized(Widget app) => ScreenUtilInit(designSize: const Size(390, 844), builder: (_, __) => app);

void main() {
  late FakePulsar pulsar;
  setUpAll(() {
    BundledTranslations.register('en', kCommsEnTranslations);
    BundledTranslations.register('af', kCommsAfTranslations);
  });
  setUp(() => pulsar = FakePulsar());

  String en(String k) => kCommsEnTranslations[k] ?? k;
  Finder key(String k) => find.byKey(ValueKey(k));
  bool on(WidgetTester t, String k) => t.widget<Switch>(key('automations.$k.switch')).value;

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1170, 3000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(_sized(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      AutomationsView(repository: AutomationsRepository(pulsar.call), look: AppSheetLook.fromAppStyle(Brightness.light), translate: en),
    ])))));
    await t.pumpAndSettle();
  }

  List<String> cmds() => [for (final c in pulsar.calls) c.$1.split('.').last];

  testWidgets('lists each one under its heading, off, with who sends and where answers go', (t) async {
    await open(t);
    expect(find.text('Sent as Acme'), findsOneWidget);
    expect(find.text('Answers go to hello@acme.co'), findsOneWidget);
    expect(find.text('BOOKINGS'), findsOneWidget);
    expect(find.text('3 days before · 12 sent'), findsOneWidget);
    expect((on(t, 'made'), on(t, 'due')), (false, false));
  });

  testWidgets('the first switch-on shows the exact words and sends nothing until the owner approves them', (t) async {
    await open(t);
    await t.tap(key('automations.made.switch'));
    await t.pumpAndSettle();
    expect(cmds(), ['list']);
    expect(find.text('Your booking on Friday 8 January'), findsOneWidget);
    expect(find.text('Hi Thandi,\n\nSee you.\n\nAcme'), findsOneWidget);
    await t.tap(key('automations.approve'));
    await t.pumpAndSettle();
    expect(pulsar.calls.last.$2, {'key': 'made', 'subject': 'Your booking on {day}', 'message': 'Hi {name},\n\nSee you.\n\n{business}'});
    expect(on(t, 'made'), isTrue);
  });

  testWidgets('one approved before goes on and off at the switch, without its words', (t) async {
    await open(t);
    await t.tap(key('automations.due.switch'));
    await t.pumpAndSettle();
    expect(pulsar.calls.last.$1, 'api.automations.switch_on');
    expect(pulsar.calls.last.$2, {'key': 'due'});
    expect(on(t, 'due'), isTrue);
    await t.tap(key('automations.due.switch'));
    await t.pumpAndSettle();
    expect(cmds().last, 'switch_off');
    expect(on(t, 'due'), isFalse);
  });

  testWidgets('changed words and days go up as a new yes, within the days allowed', (t) async {
    pulsar.items[1]['on'] = true;
    await open(t);
    await t.tap(find.text('Before it is due'));
    await t.pumpAndSettle();
    expect(key('automations.off'), findsOneWidget);
    await t.tap(key('automations.days.more'));
    await t.pump();
    await t.tap(key('automations.days.more'));
    await t.pump();
    expect(find.text('4 days before'), findsOneWidget);
    expect(key('automations.off'), findsNothing);
    await t.tap(key('automations.change'));
    await t.pump();
    await t.enterText(key('automations.message'), 'Please pay');
    await t.pump();
    await t.ensureVisible(key('automations.approve'));
    expect(find.text('Approve these words'), findsOneWidget);
    await t.tap(key('automations.approve'));
    await t.pumpAndSettle();
    expect(pulsar.calls.last.$2, {'key': 'due', 'subject': 'S', 'message': 'Please pay', 'days': 4});
  });

  testWidgets('a tapped detail goes in where the cursor is', (t) async {
    await open(t);
    await t.tap(find.text('Booking made'));
    await t.pumpAndSettle();
    await t.tap(key('automations.change'));
    await t.pump();
    await t.enterText(key('automations.message'), 'Dear ');
    await t.ensureVisible(key('automations.blank.name'));
    await t.tap(key('automations.blank.name'));
    await t.pump();
    expect(t.widget<TextField>(key('automations.message')).controller!.text, 'Dear {name}');
    expect(find.text('Dear Thandi'), findsOneWidget);
  });

  testWidgets('a refusal says why, and the switch stays as it was', (t) async {
    await open(t);
    pulsar.refuse = 'Give your company a name first';
    await t.tap(key('automations.due.switch'));
    await t.pumpAndSettle();
    expect(key('automations.problem'), findsOneWidget);
    expect(on(t, 'due'), isFalse);
    await t.tap(key('automations.made.switch'));
    await t.pumpAndSettle();
    await t.tap(key('automations.approve'));
    await t.pumpAndSettle();
    expect(key('automations.sheet.problem'), findsOneWidget);
  });

  testWidgets('a manager looks and changes nothing', (t) async {
    pulsar.owner = false;
    await open(t);
    expect(t.widget<Switch>(key('automations.due.switch')).onChanged, isNull);
    expect(find.text(en(AutomationWords.ownerOnly)), findsOneWidget);
    await t.tap(find.text('Booking made'));
    await t.pumpAndSettle();
    expect(key('automations.preview'), findsOneWidget);
    expect(key('automations.approve'), findsNothing);
    expect(key('automations.change'), findsNothing);
  });

  testWidgets('what went out says when, or why not, and one person can be stopped', (t) async {
    await open(t);
    await t.tap(key('automations.went_out'));
    await t.pumpAndSettle();
    expect(find.text('Sent 22 Dec, 09:01'), findsOneWidget);
    expect(find.text('Not sent: It is paid.'), findsOneWidget);
    await t.tap(key('automations.message.0'));
    await t.pumpAndSettle();
    await t.tap(key('automations.stop.0'));
    await t.pumpAndSettle();
    expect(pulsar.calls.where((c) => c.$1.endsWith('stop_for')).single.$2, {'email': 'thandi@example.com', 'on': 1});
    expect(find.text(en(AutomationWords.stopped)), findsOneWidget);
  });

  testWidgets('the owner picks where answers go', (t) async {
    await open(t);
    await t.tap(key('automations.answers'));
    await t.pumpAndSettle();
    await t.enterText(key('automations.answers.email'), 'desk@acme.co');
    await t.pump();
    await t.tap(key('automations.answers.save'));
    await t.pumpAndSettle();
    expect(pulsar.calls.last.$1, 'api.automations.answers_to');
    expect(pulsar.calls.last.$2, {'email': 'desk@acme.co'});
  });

  testWidgets('loads in its own shape, and offers to try again when it fails', (t) async {
    pulsar.refuse = 'No';
    await t.pumpWidget(_sized(MaterialApp(home: Scaffold(body: AutomationsView(repository: AutomationsRepository(pulsar.call), translate: en)))));
    expect(key('automations.loading'), findsOneWidget);
    await t.pump();
    pulsar.refuse = null;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Sent as Acme'), findsOneWidget);
  });

  test('every word is there in English and Afrikaans', () {
    final a = {for (final k in kCommsEnTranslations.keys) if (k.startsWith('automations_')) k};
    expect(a, isNotEmpty);
    expect({for (final k in kCommsAfTranslations.keys) if (k.startsWith('automations_')) k}, a);
  });
}
