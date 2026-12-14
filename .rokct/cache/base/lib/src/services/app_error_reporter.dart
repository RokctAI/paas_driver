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
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../constants/app_constants.dart';

/// Sends the app's errors to the hub's Error Log (`api.errors.report_app`),
/// so the hub's error dashboard shows what fails on phones.
///
/// It sends WHERE something failed (the error's type, its first line, the
/// code frames, the procedure a failed call named, the HTTP status), never
/// WHAT the person was doing: no request or response bodies, no message
/// text, no names. The hub cleans every field again and keeps the user only
/// as a one-way hash.
///
/// Quiet by design: never throws, sends each distinct error at most once per
/// [repeatAfter], and at most [maxPerRun] reports per app run.
class AppErrorReporter {
  AppErrorReporter._();

  /// The hub's address (`https://platform.usesticks.com`). Defaults to
  /// HUB_URL, else BASE_URL's origin (the Sticks app's BASE_URL is the
  /// hub's engine path, and the hub answers /api/method at its origin); an
  /// SDK may set it at boot. Empty turns reporting off.
  static String hubUrl = const String.fromEnvironment('HUB_URL').isNotEmpty
      ? const String.fromEnvironment('HUB_URL')
      : _origin(AppConstants.baseUrl);

  static String _origin(String url) {
    final u = Uri.tryParse(url);
    return u == null || !u.hasScheme || u.host.isEmpty ? '' : u.origin;
  }

  /// The app's short name sent with each report (e.g. "sticks").
  static String app = '';

  /// The signed-in user's id, if any (hashed at the hub).
  static String? Function()? user;

  /// The server the app is talking to now (host only is kept).
  static String? Function()? site;

  /// The screen on top now (the router's top page, plus any dialog or sheet
  /// over it), so a layout error names where it happened. Set by the app
  /// shell; see [newObserver].
  static String? Function()? screen;

  /// Put on the app's navigators: remembers the last dialog, sheet or page
  /// pushed outside the router, so [screen] can name it too. A new one per
  /// navigator: an observer can watch only one, and nested routers ask again.
  static NavigatorObserver newObserver() => _ScreenObserver();

  /// Replaced in tests.
  @visibleForTesting
  static Future<void> Function(Uri url, String body) send = _post;

  static const int maxPerRun = 50;
  static const Duration repeatAfter = Duration(minutes: 10);
  static const int maxFrames = 20;

  static final Map<String, DateTime> _last = {};
  static int _sent = 0;
  static String? _version;

  @visibleForTesting
  static void reset() {
    _last.clear();
    _sent = 0;
  }

  /// An uncaught error (FlutterError.onError / platformDispatcher.onError).
  /// [widget] is the widget that caused it when Flutter names one (e.g.
  /// "Column lib/src/sticks/chat_page.dart:120"), see [widgetOf].
  static void reportCrash(Object error, StackTrace? stack, {String kind = 'flutter', String? widget}) =>
      _report(
        kind: kind,
        errorType: error.runtimeType.toString(),
        message: '$error',
        where: _where(widget),
        frames: framesOf(stack),
      );

  static String? _where(String? widget) {
    String? on;
    try {
      on = screen?.call();
    } catch (_) {}
    final top = _ScreenObserver.top;
    if (top != null && top.isNotEmpty && top != on) on = on == null ? top : '$on > $top';
    final parts = [
      if (on != null && on.isNotEmpty) 'screen $on',
      if (widget != null && widget.isNotEmpty) 'widget $widget',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// The widget Flutter blames in [details] ("The relevant error-causing
  /// widget was: Column file:///…/lib/x.dart:12:7"), as "Column lib/x.dart:12".
  /// For an overflow it falls back to the creator chain's first page widget.
  static String? widgetOf(FlutterErrorDetails details) {
    try {
      final text = details.toString();
      final m = RegExp(r'relevant error-causing widget was:\s*\n?\s*(\w+)(?:[^\n]*?(lib/[^\s:]+\.dart):(\d+))?')
          .firstMatch(text);
      if (m != null) {
        return m.group(2) == null ? m.group(1) : '${m.group(1)} ${m.group(2)}:${m.group(3)}';
      }
      final c = RegExp(r'creator: ([^\n]+)').firstMatch(text);
      if (c != null) {
        final page = c.group(1)!.split(' ← ').map((e) => e.trim()).firstWhere(
              (w) => RegExp(r'(Page|Screen|Sheet|Dialog|View)$').hasMatch(w),
              orElse: () => c.group(1)!.split(' ← ').first.trim(),
            );
        return page;
      }
    } catch (_) {}
    return null;
  }

  /// A failed call to a server: [where] names the procedure or path only
  /// (e.g. "rpc models/list"), never its input.
  /// [reason] is the server's own short answer (e.g. "Not permitted"), so the
  /// hub's error mail says what went wrong without digging (Ray, 2026-12-12).
  static void reportCall(String where, {int? status, String reason = '', Object? error, StackTrace? stack}) => _report(
        kind: 'api',
        where: where,
        status: status,
        errorType: error == null ? 'HTTP error' : error.runtimeType.toString(),
        message: error == null ? (reason.length > 300 ? '${reason.substring(0, 300)}…' : reason) : '$error',
        frames: framesOf(stack),
      );

  /// "file:function:line" for each frame of [stack], newest first.
  static List<String> framesOf(StackTrace? stack) {
    if (stack == null) return const [];
    final out = <String>[];
    final re = RegExp(r'^#\d+\s+(\S.*?)\s+\((.+?):(\d+)(?::\d+)?\)$');
    for (final line in stack.toString().split('\n')) {
      final m = re.firstMatch(line.trim());
      if (m == null) continue;
      final fn = m.group(1)!.replaceAll(RegExp(r'[^A-Za-z0-9_.<>@$ -]'), '');
      out.add('${m.group(2)}:$fn:${m.group(3)}');
      if (out.length >= maxFrames) break;
    }
    return out;
  }

  static String _platform() {
    if (kIsWeb) return 'web';
    try {
      return Platform.operatingSystem;
    } catch (_) {
      return 'unknown';
    }
  }

  static void _report({
    required String kind,
    required String errorType,
    String message = '',
    String? where,
    int? status,
    List<String> frames = const [],
  }) {
    try {
      final hub = hubUrl.trim();
      if (hub.isEmpty || _sent >= maxPerRun) return;
      final key = '$kind|$errorType|$where|$status|${frames.take(3).join(',')}';
      final now = DateTime.now();
      final last = _last[key];
      if (last != null && now.difference(last) < repeatAfter) return;
      _last[key] = now;
      _sent++;
      final firstLine = message.split('\n').first;
      unawaited(_deliver(hub, {
        'kind': kind,
        'error_type': errorType,
        'message': firstLine.length > 300 ? firstLine.substring(0, 300) : firstLine,
        'where': ?where,
        'status': ?status,
        'frames': frames,
        'platform': _platform(),
      }));
    } catch (_) {}
  }

  static Future<void> _deliver(String hub, Map<String, Object?> body) async {
    try {
      _version ??= await PackageInfo.fromPlatform()
          .then((i) => '${i.version}+${i.buildNumber}', onError: (Object _) => '');
      final siteUrl = site?.call();
      final payload = {
        ...body,
        'app': app.isNotEmpty ? app : AppConstants.appTitle.toLowerCase(),
        'version': _version,
        'site': siteUrl == null ? null : (Uri.tryParse(siteUrl)?.host ?? ''),
        'user': user?.call(),
      };
      final base = hub.endsWith('/') ? hub.substring(0, hub.length - 1) : hub;
      await send(Uri.parse('$base/api/method/api.errors.report_app'), jsonEncode(payload));
    } catch (_) {}
  }

  static Future<void> _post(Uri url, String body) async {
    await http
        .post(url, headers: const {'content-type': 'application/json'}, body: body)
        .timeout(const Duration(seconds: 10));
  }
}

class _ScreenObserver extends NavigatorObserver {
  static String? top;

  static String? _name(Route<dynamic>? r) {
    if (r == null) return null;
    final n = r.settings.name;
    return n != null && n.isNotEmpty ? n : r.runtimeType.toString().split('<').first;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => top = _name(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => top = _name(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => top = _name(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => top = _name(newRoute);
}
