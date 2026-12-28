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

// One notification look for every app (Ray 2026-12-20): on Android 11+ each
// notice is a conversation with the app's own logo large and its small icon
// at the corner. The shell makes the shortcut; these check what the Dart side
// asks for and how it draws the notice, and that it stays plain otherwise.

import 'package:comms_sdk/comms_sdk.dart'
    show LocalNotifications, NotifyConversation, NotifyLook;
import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final calls = <(String, Map<String, Object?>?)>[];

  setUp(() {
    calls.clear();
    NotifyLook.isAndroid = () => true;
    NotifyLook.invoke = (method, [args]) async {
      calls.add((method, args));
      return {'id': 'rokct_look.${args?['key']}', 'app': 'Supacharge'};
    };
  });
  tearDown(NotifyLook.reset);

  test('asks the shell for the conversation of the notice title', () async {
    final c = await NotifyLook.conversation(name: 'Lesson in 15 minutes');
    expect(calls.single.$1, 'conversation');
    expect(calls.single.$2?['name'], 'Lesson in 15 minutes');
    expect(calls.single.$2?['key'], NotifyLook.keyFor('Lesson in 15 minutes'));
    expect(c?.id, 'rokct_look.${NotifyLook.keyFor('Lesson in 15 minutes')}');
    expect(c?.app, 'Supacharge');
  });

  test('the same title always gives the same key', () {
    expect(NotifyLook.keyFor('Order on its way'), NotifyLook.keyFor('Order on its way'));
    expect(NotifyLook.keyFor('Order on its way'), isNot(NotifyLook.keyFor('Order ready')));
  });

  test('plain notice off Android, with no title, or without the bridge', () async {
    NotifyLook.isAndroid = () => false;
    expect(await NotifyLook.conversation(name: 'Hi'), isNull);
    NotifyLook.isAndroid = () => true;
    expect(await NotifyLook.conversation(name: '  '), isNull);
    NotifyLook.invoke = (method, [args]) async =>
        throw MissingPluginException('no NotifyLook in this shell');
    expect(await NotifyLook.conversation(name: 'Hi'), isNull);
    NotifyLook.invoke = (method, [args]) async => null; // older phone
    expect(await NotifyLook.conversation(name: 'Hi'), isNull);
    expect(calls, isEmpty);
  });

  test('an alert in the look is a one-message conversation from its title', () {
    const look = NotifyConversation(id: 'rokct_look.abc', app: 'Juvo');
    final d = LocalNotifications.groupedDetails(
      'orders',
      look: look,
      title: 'Order on its way',
      body: 'Your driver is 5 minutes away',
    );
    expect(d.shortcutId, 'rokct_look.abc');
    expect(d.groupKey, look.alone, reason: 'in a group with others Android takes its small icon off');
    expect(d.channelId, LocalNotifications.alertsChannelId);
    expect(d.importance, Importance.max);
    final s = d.styleInformation! as MessagingStyleInformation;
    expect(s.person.name, 'Juvo');
    expect(s.groupConversation, false);
    final m = s.messages!.single;
    expect(m.text, 'Your driver is 5 minutes away');
    expect(m.person?.name, 'Order on its way');
    expect(m.person?.key, 'rokct_look.abc');
  });

  test('the words stay the same: a title-only alert shows its title', () {
    const look = NotifyConversation(id: 'x', app: 'Juvo');
    final s = LocalNotifications.lookStyle(look, title: 'Order ready', body: '');
    expect(s.messages!.single.text, 'Order ready');
  });

  test('several senders at once: each by itself, no heading; an older phone keeps the heading', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    TestWidgetsFlutterBinding.ensureInitialized();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final shown = <Map<Object?, Object?>>[];
    const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(plugin, (c) async {
      if (c.method == 'show') shown.add(((c.arguments as Map)['platformSpecifics'] as Map).cast());
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));

    await LocalNotifications.show(id: 1, title: 'Thandi', body: 'Hi', group: 'team');
    await LocalNotifications.show(id: 2, title: 'Sipho', body: 'Hello', group: 'team');
    await LocalNotifications.show(id: 3, title: 'Lerato', body: 'Good day');
    expect(shown.map((s) => s['setAsGroupSummary']), everyElement(false));
    expect(shown.map((s) => s['groupKey']).toSet(), hasLength(3));
    expect(shown.map((s) => s['groupKey']), everyElement(isNotNull), reason: 'Android gathers the ones without a group itself');

    shown.clear();
    NotifyLook.invoke = (method, [args]) async => null; // Android 10
    await LocalNotifications.show(id: 1, title: 'Thandi', body: 'Hi', group: 'team');
    expect(shown.map((s) => (s['groupKey'], s['setAsGroupSummary'])), [('team', false), ('team', true)]);
  });

  test('without a conversation the alert is the plain one', () {
    final d = LocalNotifications.groupedDetails('orders');
    expect(d.styleInformation, isNull);
    expect(d.shortcutId, isNull);
    expect(LocalNotifications.alertDetails.styleInformation, isNull);
    expect(LocalNotifications.alertDetails.shortcutId, isNull);
  });

  test('a reminder in the look is timed when it fires', () {
    const look = NotifyConversation(id: 'r', app: 'Supacharge');
    final at = DateTime(2026, 12, 21, 9);
    final d = LocalNotifications.reminderDetails(
      look: look,
      title: 'Maths lesson',
      body: 'Starts in 15 minutes',
      at: at,
    );
    expect(d.channelId, 'todo_reminders');
    expect((d.shortcutId, d.groupKey), ('r', look.alone));
    final m = (d.styleInformation! as MessagingStyleInformation).messages!.single;
    expect((m.text, m.timestamp), ('Starts in 15 minutes', at));
    final plain = LocalNotifications.reminderDetails();
    expect((plain.styleInformation, plain.shortcutId), (null, null));
  });
}
