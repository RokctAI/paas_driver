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

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:base_sdk/src/services/route_memory.dart';

/// A page another app (our launcher) or a notification asks this app for.
///
/// The launcher asks for a job by address: `rokct:/tasks?from=launcher`,
/// `rokct:/calc?from=launcher`. An app that has a page of its own for that
/// job says so once at start, in a di_hook of its home SDK:
///
/// ```dart
/// AskedPage.own('/tasks', '/sticks?tab=1', onHome: () => SticksHome.openTab(1));
/// ```
///
/// and the ask goes straight to it; the shared page is never drawn there. An
/// app that says nothing opens the page asked for, and one that has no such
/// page opens its home.
///
/// Why fixed (fixed by Claude Duet, 2026-12-24; Ray: "It's like launcher ask
/// for a page sticks doesn't say I don't have this see this one instead"):
/// the router took the address as it came, and put the start page (the
/// splash, `/`) under the page asked for. The splash then finished and put
/// home in place of that page, also when the app was already open; on a cold
/// start [RouteMemory] brought it back once more. So the page flashed by, and
/// Sticks showed the shared tasks page and never its own. Now a page asked
/// for waits until home is up, and opens on it.
class AskedPage {
  AskedPage._();

  /// The scheme our launcher asks with.
  static const String scheme = 'rokct';

  static final Map<String, _OwnPage> _own = <String, _OwnPage>{};
  static RootStackRouter? _router;

  /// Asked for while the app was starting or nobody was signed in: opens
  /// once home is up ([openOnHome]).
  static _OwnPage? _waiting;

  /// Names this app's own page for the job at address [asked] (and what lies
  /// under it, such as `/tasks/run`).
  ///
  /// [onHome] is for a page that is a part of home, such as a tab: it brings
  /// the home on screen to it, and answers false when home isn't there, which
  /// then opens at [page].
  static void own(String asked, String page, {bool Function()? onHome}) =>
      _own[asked] = _OwnPage(page, onHome);

  /// Called once by the app shell with its root router.
  static void attach(RootStackRouter router) => _router = router;

  /// The router's address reader (`deepLinkTransformer`): the router drops an
  /// address it has no page for without a word, so an ask for one is read as
  /// the start page and [open] still hears of it.
  static Future<Uri> readable(Uri uri) async =>
      !kIsWeb && uri.scheme == scheme ? Uri(path: '/') : uri;

  /// The router's `deepLinkBuilder`.
  static DeepLink open(PlatformDeepLink link) {
    final RootStackRouter? router = _router;
    // A browser's address bar is the person's own: it opens what it says.
    if (kIsWeb || router == null) return link;
    final _OwnPage? page = _pageFor(router, link.configuration.uri);
    if (link.initial || _starting(router)) {
      if (page != null) _waiting = page;
      return link.initial ? DeepLink.defaultPath : DeepLink.none;
    }
    if (page != null) _go(router, page);
    return DeepLink.none;
  }

  /// For [AppHelpers.goHome], in place of opening home: the page that waits
  /// is a part of home, so home opens on it at once. False when none is.
  static bool openAsHome() {
    final RootStackRouter? router = _router;
    final _OwnPage? page = _waiting;
    if (router == null || page == null || page.onHome == null) return false;
    _waiting = null;
    router.replaceNamed<Object?>(page.path);
    return true;
  }

  /// For [AppHelpers.goHome], once home is opened: opens the page that waits
  /// on top of it. False when none does.
  static bool openOnHome() {
    final RootStackRouter? router = _router;
    final _OwnPage? page = _waiting;
    if (router == null || page == null) return false;
    _waiting = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _go(router, page));
    return true;
  }

  /// The page to open for [uri]; [_home] when our launcher asks for one this
  /// app doesn't have, null when there is nothing to open.
  static _OwnPage? _pageFor(RootStackRouter router, Uri uri) {
    final String path = uri.path;
    for (final MapEntry<String, _OwnPage> e in _own.entries) {
      if (path == e.key || path.startsWith('${e.key}/')) return e.value;
    }
    if (path.length > 1) {
      final String url = Uri(path: path, query: uri.hasQuery ? uri.query : null).toString();
      if (RouteMemory.rebuildable(router, url)) return _OwnPage(url, null);
    }
    return uri.scheme == scheme ? _home : null;
  }

  /// The app's home as it is, nothing on top.
  static const _OwnPage _home = _OwnPage('', null);

  static void _go(RootStackRouter router, _OwnPage page) {
    try {
      final bool Function()? onHome = page.onHome;
      if (onHome != null || page.path.isEmpty) router.popUntilRoot();
      if (page.path.isEmpty) return;
      if (onHome == null) {
        router.navigateNamed(page.path);
      } else if (!onHome()) {
        router.replaceNamed<Object?>(page.path);
      }
    } catch (e) {
      debugPrint('==> AskedPage could not open ${page.path}: $e');
    }
  }

  /// No home yet: the splash, a sign-in page, no connection or maintenance.
  static bool _starting(RootStackRouter router) {
    try {
      return !router.hasEntries || RouteMemory.startUp(router.currentUrl);
    } catch (_) {
      return true;
    }
  }

  /// For tests: forget the router, the app's own pages and what waits.
  @visibleForTesting
  static void reset() {
    _own.clear();
    _router = null;
    _waiting = null;
  }
}

class _OwnPage {
  const _OwnPage(this.path, this.onHome);

  final String path;
  final bool Function()? onHome;
}
