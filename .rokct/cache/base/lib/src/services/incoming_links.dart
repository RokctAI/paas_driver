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
import 'dart:io' show Platform, Process;

import 'package:app_links/app_links.dart' as plugin;
import 'package:flutter/foundation.dart';

/// Links from outside that open this app: Android App Links and custom
/// schemes (`usesticks://link-workspace?...`), and custom schemes on Windows.
///
/// base_sdk owns the transport; an SDK owns what a link does. Each SDK
/// listens for its own action: the custom scheme's host
/// (`usesticks://link-workspace` is `link-workspace`), or for an https link
/// the first path segment (`https://x/link-workspace?...`). A link that
/// arrives before anyone listens for its action (the app was cold-started by
/// it) is held, and handed to the first listener for that action. Only the
/// newest held link per action is kept.
///
/// Platform setup stays with the SDK that owns the scheme: on Android an
/// `<activity-alias>` to `.MainActivity` with the scheme's intent-filter
/// (manifest `host_integration`), on Windows [registerScheme] once at boot.
/// Web and the other desktops: whatever the plugin gives, else nothing.
abstract class IncomingLinks {
  IncomingLinks._();

  static Stream<Uri>? _source;
  static StreamSubscription<Uri>? _sub;
  static final Map<String, List<void Function(Uri)>> _listeners = {};
  static final Map<String, Uri> _held = {};

  /// Starts listening. Called once from main(); later calls do nothing.
  /// [source] replaces the platform plugin (tests).
  static void start({Stream<Uri>? source}) {
    if (_sub != null) return;
    try {
      _source = source ?? plugin.AppLinks().uriLinkStream;
      _sub = _source!.listen(_deliver, onError: (Object e) => debugPrint('IncomingLinks: $e'));
    } catch (e) {
      // No plugin in this build (tests, unsupported platform): no links.
      debugPrint('IncomingLinks not started: $e');
    }
  }

  /// The action a link names: a custom scheme's host, or an https link's
  /// first path segment. Empty when it names none.
  static String actionOf(Uri uri) {
    if (uri.scheme == 'https' || uri.scheme == 'http') {
      return uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
    }
    return uri.host;
  }

  static void _deliver(Uri uri) {
    final action = actionOf(uri);
    if (action.isEmpty) return;
    final listeners = _listeners[action];
    if (listeners == null || listeners.isEmpty) {
      _held[action] = uri;
      return;
    }
    for (final l in List.of(listeners)) {
      l(uri);
    }
  }

  /// Calls [onLink] for each link naming [action], starting with one that
  /// arrived before anyone listened. Call the returned function to stop.
  static VoidCallback listen(String action, void Function(Uri uri) onLink) {
    (_listeners[action] ??= []).add(onLink);
    final held = _held.remove(action);
    if (held != null) scheduleMicrotask(() => onLink(held));
    return () => _listeners[action]?.remove(onLink);
  }

  /// Windows: points the custom [scheme] at this executable for the signed-in
  /// Windows user (HKCU, no admin), so `scheme://...` opens the app. Safe to
  /// call at every start; does nothing elsewhere. A packaged (MSIX) build
  /// registers the scheme in its manifest instead.
  static Future<void> registerScheme(String scheme) async {
    if (kIsWeb || !Platform.isWindows) return;
    if (!RegExp(r'^[a-z][a-z0-9+.-]*$').hasMatch(scheme)) return;
    final key = r'HKCU\Software\Classes\' + scheme;
    final exe = Platform.resolvedExecutable;
    try {
      await Process.run('reg', ['add', key, '/ve', '/d', 'URL:$scheme', '/f']);
      await Process.run('reg', ['add', key, '/v', 'URL Protocol', '/d', '', '/f']);
      await Process.run('reg', ['add', '$key\\shell\\open\\command', '/ve', '/d', '"$exe" "%1"', '/f']);
    } catch (e) {
      debugPrint('IncomingLinks: scheme $scheme not registered: $e');
    }
  }

  @visibleForTesting
  static Future<void> reset() async {
    await _sub?.cancel();
    _sub = null;
    _source = null;
    _listeners.clear();
    _held.clear();
  }
}
