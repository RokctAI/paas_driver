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

// One notification look for every app (Ray 2026-12-20: "Can that look be the
// standard all app use?", "Every SDK has jurisdiction": notifications are
// comms_sdk's; built by Claude Duet). On Android 11 and newer a notice is
// drawn as a conversation: the app's own logo large with its small icon at
// the corner, the header "<name> · <app> · now". That needs a long-lived
// shortcut, which only native code can make: the app shell's NotifyLook.kt
// (comms_sdk's template, registered by base_sdk MainActivity's
// OPTIONAL_BRIDGES) makes it, and this asks for it. LocalNotifications draws
// every alert and reminder with it. Everything fails quiet: no shortcut
// (older phone, other platform, a shell without the bridge) means the plain
// notice with the same words.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;

/// The conversation a notice is drawn in: [id] goes to the notification's
/// shortcut id, [app] is the app's own name, as the launcher shows it.
@immutable
class NotifyConversation {
  const NotifyConversation({required this.id, required this.app});

  final String id;
  final String app;

  /// The group of its notices: the conversation's own, without a heading, as NotifyLook.kt `alone`. Under a shared one
  /// Android moves the small icon and the app's name to the heading, and the look is gone.
  String get alone => 'alone.$id';
}

abstract class NotifyLook {
  static const _channel = MethodChannel('rokct.comms_sdk/notify_look');

  /// Test seam for the platform channel.
  @visibleForTesting
  static Future<Object?> Function(String method, [Map<String, Object?>? args])? invoke;

  /// Test seam for the platform (Android is the only one with the look).
  @visibleForTesting
  static bool Function()? isAndroid;

  @visibleForTesting
  static void reset() {
    invoke = null;
    isAndroid = null;
  }

  static Future<Object?> _call(String method, [Map<String, Object?>? args]) =>
      (invoke ?? _channel.invokeMethod<Object?>)(method, args);

  static bool get _android =>
      (isAndroid ?? () => !kIsWeb && defaultTargetPlatform == TargetPlatform.android)();

  /// A stable key for a sender name: notices from the same [name] share one
  /// conversation. A fixed fold of the code units, because String.hashCode
  /// may change between runs and would leave old shortcuts behind.
  static String keyFor(String name) {
    var h = 17;
    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h.toRadixString(36);
  }

  /// The conversation for notices headed [name], kept apart by [key]
  /// (default: [keyFor] of [name]). Null below Android 11, on other
  /// platforms, or when the shell has no NotifyLook bridge.
  static Future<NotifyConversation?> conversation({
    required String name,
    String? key,
  }) async {
    final n = name.trim();
    if (!_android || n.isEmpty) return null;
    try {
      final r = await _call('conversation', {'key': key ?? keyFor(n), 'name': n});
      if (r is! Map) return null;
      final id = r['id'];
      final app = r['app'];
      if (id is! String || id.isEmpty) return null;
      return NotifyConversation(id: id, app: app is String && app.isNotEmpty ? app : n);
    } catch (e) {
      debugPrint('==> NotifyLook: plain notice: $e');
      return null;
    }
  }

  /// Removes the conversations [keys] (their notices were cleared).
  static Future<void> forget(List<String> keys) async {
    if (!_android || keys.isEmpty) return;
    try {
      await _call('forget', {'keys': keys});
    } catch (_) {}
  }
}
