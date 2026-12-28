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


import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'notify_look.dart';

/// One button on a notice: what it says, and the word that
/// [LocalNotifications.opened] tells when it is pressed.
class NoticeAction {
  final String label, word;
  const NoticeAction(this.label, this.word);
}

class LocalNotifications {
  /// Windows toast attribution. The SDK is app-agnostic, so the display
  /// name and AppUserModelID come from compile-time defines with neutral
  /// defaults — hosts brand the toast with
  /// `--dart-define=APP_NAME=Supacharge --dart-define=WINDOWS_AUMID=Rokct.Supacharge`.
  /// Works unpackaged (no MSIX identity needed): flutter_local_notifications
  /// registers the AUMID/GUID pair itself. MSIX packaging only improves
  /// attribution (real app icon, notification settings entry) and can be
  /// added host-side later without touching this file.
  static const String windowsAppName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Rokct',
  );
  static const String windowsAppUserModelId = String.fromEnvironment(
    'WINDOWS_AUMID',
    defaultValue: 'Rokct.CommsSdk',
  );

  /// Identifies the notification activation callback (COM registration).
  /// Generated once for comms_sdk and hardcoded on purpose: Windows keys the
  /// registration by this value, so it must stay stable across releases —
  /// changing it orphans previously registered activations. Do NOT rotate.
  static const String windowsNotificationGuid =
      '911643dc-6203-4da4-bb32-b467d98fac8f';

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// The shared plugin instance, for comms_sdk's own device sinks
  /// (`DeviceLiveActivitySink`) that need notification details this
  /// wrapper does not expose.
  static FlutterLocalNotificationsPlugin get plugin => _notificationsPlugin;

  static Future<void>? _initializing;

  /// [initialize] at most once per process; later callers join the first.
  static Future<void> ensureInitialized() =>
      _initializing ??= initialize().catchError((Object e) {
        _initializing = null;
        throw e;
      });

  static Future<void> initialize() async {
    tz.initializeTimeZones();
    // The small status-bar icon is the app's own white silhouette,
    // res/drawable/notification_icon.png, which every app shell carries
    // (base_sdk's Android template; FCM uses the same file). A full-colour
    // launcher icon draws as a grey square there, so it is only the
    // fallback for an app without the file.
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings(androidSmallIcon);
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
    const WindowsInitializationSettings initializationSettingsWindows =
        WindowsInitializationSettings(
          appName: windowsAppName,
          appUserModelId: windowsAppUserModelId,
          guid: windowsNotificationGuid,
        );
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
          windows: initializationSettingsWindows,
        );
    try {
      await _notificationsPlugin.initialize(initializationSettings, onDidReceiveNotificationResponse: _answered);
    } on PlatformException catch (e) {
      if (e.code != 'invalid_icon') rethrow;
      await _notificationsPlugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings(androidFallbackIcon),
          iOS: initializationSettingsDarwin,
          windows: initializationSettingsWindows,
        ),
        onDidReceiveNotificationResponse: _answered,
      );
    }
  }

  static final StreamController<String> _opened = StreamController.broadcast();

  /// What the person opened from a notice while the app runs: the button's
  /// own word when they pressed its button, else the notice's payload. A
  /// notice that carries none isn't told. For one that started the app, ask
  /// [openedAtStart].
  static Stream<String> get opened => _opened.stream;

  static void _answered(NotificationResponse r) {
    final what = saidBy(r);
    if (what != null) _opened.add(what);
  }

  /// The word of [r]: its button's, else its payload. Public for tests.
  static String? saidBy(NotificationResponse? r) {
    for (final w in [r?.actionId, r?.payload]) {
      if (w != null && w.isNotEmpty) return w;
    }
    return null;
  }

  static bool _startTold = false;

  /// What the person opened when a notice started the app; null when it was
  /// started any other way, and after the first time it was asked.
  static Future<String?> openedAtStart() async {
    if (_startTold || kIsWeb) return null;
    _startTold = true;
    try {
      await ensureInitialized();
      final d = await _notificationsPlugin.getNotificationAppLaunchDetails();
      return d?.didNotificationLaunchApp == true ? saidBy(d!.notificationResponse) : null;
    } catch (_) {
      return null;
    }
  }

  /// The small icon every app shell ships in res/drawable.
  static const String androidSmallIcon = '@drawable/notification_icon';
  static const String androidFallbackIcon = '@mipmap/ic_launcher';

  /// The channel [show] posts on. A new id (was `general_notifications`):
  /// Android keeps a channel's importance from the first time it was made,
  /// so a phone that once made the old one quieter never popped these down.
  static const String alertsChannelId = 'alerts';

  /// What [show] posts with on Android: high importance so the alert
  /// slides down over the screen (heads-up) with sound and vibration,
  /// marked as a message. Public for tests.
  static const AndroidNotificationDetails alertDetails =
      AndroidNotificationDetails(
        alertsChannelId,
        'Alerts',
        channelDescription: 'Messages and things that need you',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.message,
        playSound: true,
        enableVibration: true,
      );

  /// Shows an immediate notification on any initialized platform
  /// (Android/iOS/Windows). Callers are expected to wrap this fail-open —
  /// it throws if [initialize] has not run on this platform.
  ///
  /// On Android 11 and newer it is drawn in the look every app shares
  /// ([NotifyLook]): the app's own logo large with its small icon
  /// at the corner, headed "[title] · <app> · now". Older phones, and a
  /// shell without the bridge, get the plain notice with the same words.
  ///
  /// With [group] (any stable string, e.g. one per sender) Android stacks
  /// every notification with the same group under one heading, [groupTitle]
  /// (default: the group's first title), and a new alert does not replace
  /// the earlier ones as long as the caller gives it its own [id]. In the
  /// shared look there is no heading: each notice stands by itself. iOS
  /// groups by thread id and Windows ignores it.
  static Future<void> show({
    required int id,
    required String title,
    required String body,
    String? group,
    String? groupTitle,
  }) async {
    final look = await NotifyLook.conversation(name: title);
    if (group == null) {
      await _notificationsPlugin.show(
        id,
        title,
        body,
        NotificationDetails(
          android: look == null
              ? alertDetails
              : groupedDetails(null, look: look, title: title, body: body),
          iOS: const DarwinNotificationDetails(),
          windows: const WindowsNotificationDetails(),
        ),
      );
      return;
    }
    await _notificationsPlugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: groupedDetails(group, look: look, title: title, body: body),
        iOS: DarwinNotificationDetails(threadIdentifier: group),
        windows: const WindowsNotificationDetails(),
      ),
    );
    // In the shared look each sender stands by itself: a heading would take the
    // small icon and the app's name off the notices under it.
    if (look != null) return;
    // The heading: one silent summary per group so Android folds the group
    // even when it has fewer than four members. Android only: elsewhere the
    // plugin would post it as a second toast or banner.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _notificationsPlugin.show(
      summaryId(group),
      groupTitle ?? title,
      body,
      NotificationDetails(android: summaryDetails(group)),
    );
  }

  /// The shared look's style ([NotifyLook]): one message, [body]
  /// (or [title] when there is no body), from [title], in the conversation
  /// [look]. Public for tests.
  static MessagingStyleInformation lookStyle(
    NotifyConversation look, {
    required String title,
    required String body,
    DateTime? at,
  }) =>
      MessagingStyleInformation(
        Person(name: look.app, key: 'me'),
        groupConversation: false,
        messages: [
          Message(
            body.trim().isEmpty ? title : body,
            at ?? DateTime.now(),
            Person(name: title, key: look.id),
          ),
        ],
      );

  /// Fixed id of a group's summary notification. Public for tests.
  /// A fixed fold of the code units: String.hashCode may change between
  /// runs or Dart versions, which would orphan an old summary.
  static int summaryId(String group) {
    var h = 17;
    for (final c in group.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  /// [alertDetails] plus the group key ([group] may be null), drawn in the
  /// shared look when [look] is given, and then in that conversation's own group. Public for tests.
  static AndroidNotificationDetails groupedDetails(
    String? group, {
    NotifyConversation? look,
    String title = '',
    String body = '',
  }) =>
      AndroidNotificationDetails(
        alertsChannelId,
        'Alerts',
        channelDescription: 'Messages and things that need you',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.message,
        playSound: true,
        enableVibration: true,
        groupKey: look?.alone ?? group,
        styleInformation:
            look == null ? null : lookStyle(look, title: title, body: body),
        shortcutId: look?.id,
      );

  /// The group heading: silent, so only the member alert makes a sound.
  static AndroidNotificationDetails summaryDetails(String group) =>
      AndroidNotificationDetails(
        alertsChannelId,
        'Alerts',
        channelDescription: 'Messages and things that need you',
        importance: Importance.max,
        priority: Priority.max,
        groupKey: group,
        setAsGroupSummary: true,
        groupAlertBehavior: GroupAlertBehavior.children,
        onlyAlertOnce: true,
      );

  /// Shows [title] and [body] once at [scheduledDate], with the app closed
  /// too. A date already past does nothing.
  ///
  /// On Android the time is kept by the phone's alarms, which reach the app
  /// through the plugin's two receivers; this SDK's manifest puts them in
  /// every app (without them nothing ever showed). Android 14 and newer let
  /// an app wake the phone to the minute only if the person allows it. It is
  /// not asked: the notice then comes within a few minutes of the time.
  ///
  /// [payload] is what [opened] tells when the person taps it. [action] adds
  /// one button that opens the app too and tells its own [NoticeAction.word];
  /// Android and Windows show it, an iPhone only the notice.
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    NoticeAction? action,
  }) async {
    // Only schedule if the date is in the future
    if (scheduledDate.isBefore(DateTime.now())) return;
    await ensureInitialized();

    // The shortcut is made now and stays (long-lived), so the reminder
    // shows in the shared look when it fires.
    final look = await NotifyLook.conversation(name: title);
    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      NotificationDetails(
        android: reminderDetails(
          look: look,
          title: title,
          body: body,
          at: scheduledDate,
          action: action,
        ),
        iOS: const DarwinNotificationDetails(),
        windows: WindowsNotificationDetails(
          actions: [if (action != null) WindowsAction(content: action.label, arguments: action.word)],
        ),
      ),
      androidScheduleMode: await scheduleMode(),
      payload: payload,
    );
  }

  /// To the minute where the phone lets this app, else about the time. Asking
  /// for the exact one without leave throws and shows nothing. Public for
  /// tests.
  static Future<AndroidScheduleMode> scheduleMode() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    final allowed = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.canScheduleExactNotifications()
        .catchError((Object _) => false);
    return allowed == true
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// What [scheduleNotification] posts with on Android, in the shared look
  /// when [look] is given. Public for tests.
  static AndroidNotificationDetails reminderDetails({
    NotifyConversation? look,
    String title = '',
    String body = '',
    DateTime? at,
    NoticeAction? action,
  }) =>
      AndroidNotificationDetails(
        'todo_reminders',
        'Todo Reminders',
        channelDescription: 'Reminders for your tasks',
        importance: Importance.max,
        priority: Priority.high,
        styleInformation: look == null
            ? null
            : lookStyle(look, title: title, body: body, at: at),
        shortcutId: look?.id,
        groupKey: look?.alone,
        actions: action == null
            ? null
            : [AndroidNotificationAction(action.word, action.label, showsUserInterface: true, cancelNotification: true)],
      );

  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }
}
