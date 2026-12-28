// A reminder set for a time shows on an Android phone (agent queue item 483):
// the app declares the plugin's receivers, and a phone that won't let the app
// wake it to the minute gets the reminder about then, never an error.
import 'dart:convert';
import 'dart:io';

import 'package:comms_sdk/comms_sdk.dart' show LocalNotifications, NoticeAction;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every app that has this SDK declares what Android hands a timed notice through', () {
    final m = jsonDecode(File('manifest.json').readAsStringSync()) as Map;
    final xml = ((m['host_integration'] as Map)['android_application_xml'] as List).join();
    for (final name in ['ScheduledNotificationReceiver', 'ScheduledNotificationBootReceiver']) {
      expect(xml, contains('com.dexterous.flutterlocalnotifications.$name"'));
    }
    expect(xml, contains('android.intent.action.BOOT_COMPLETED'));
    final permissions = (m['platform_permissions'] as Map)['android'] as List;
    expect(permissions, containsAll(['android.permission.RECEIVE_BOOT_COMPLETED', 'android.permission.SCHEDULE_EXACT_ALARM']));
  });

  group('on Android', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final calls = <MethodCall>[];
    bool exact = true;

    setUp(() {
      calls.clear();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'canScheduleExactNotifications') return exact;
        return call.method == 'initialize' ? true : null;
      });
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    Future<Map> schedule(DateTime at) async {
      await LocalNotifications.scheduleNotification(id: 7, title: 'Finish the quote', body: 'Until 10:00', scheduledDate: at);
      return calls.where((c) => c.method == 'zonedSchedule').single.arguments as Map;
    }

    test('to the minute where the phone allows it, else about then', () async {
      expect('${((await schedule(DateTime.now().add(const Duration(hours: 1))))['platformSpecifics'] as Map)['scheduleMode']}', contains('exactAllowWhileIdle'));
      calls.clear();
      exact = false;
      final late = await schedule(DateTime.now().add(const Duration(hours: 1)));
      expect('${(late['platformSpecifics'] as Map)['scheduleMode']}', contains('inexactAllowWhileIdle'));
      expect((late['id'], late['title']), (7, 'Finish the quote'));
    });

    test('one with a button carries its words, and what the person opened is told', () async {
      await LocalNotifications.scheduleNotification(
        id: 8,
        title: 'The briefing starts at 10:00',
        body: 'Municipal Shelter',
        scheduledDate: DateTime.now().add(const Duration(hours: 1)),
        payload: 'open',
        action: const NoticeAction('Record', 'record'),
      );
      final set = calls.where((c) => c.method == 'zonedSchedule').single.arguments as Map;
      final (:actions, :payload) = (actions: (set['platformSpecifics'] as Map)['actions'] as List, payload: set['payload']);
      expect(payload, 'open');
      expect(((actions.single as Map)['id'], (actions.single as Map)['title'], (actions.single as Map)['showsUserInterface']), ('record', 'Record', true));
      NotificationResponse r({String? action, String? payload}) => NotificationResponse(
        notificationResponseType: action == null ? NotificationResponseType.selectedNotification : NotificationResponseType.selectedNotificationAction,
        actionId: action,
        payload: payload,
      );
      expect(LocalNotifications.saidBy(r(action: 'record', payload: 'open')), 'record');
      expect(LocalNotifications.saidBy(r(payload: 'open')), 'open');
      expect(LocalNotifications.saidBy(r(payload: '')), isNull, reason: 'a reminder that carries nothing opens the app only');
    });

    test('a time already past sets nothing', () async {
      await LocalNotifications.scheduleNotification(id: 7, title: 'x', body: 'y', scheduledDate: DateTime.now().subtract(const Duration(minutes: 1)));
      expect(calls.where((c) => c.method == 'zonedSchedule'), isEmpty);
    });
  });
}
