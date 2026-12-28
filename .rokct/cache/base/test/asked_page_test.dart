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

// Our launcher asks an app for a page by address (Ray, 2026-12-24: "It's like
// launcher ask for a page sticks doesn't say I don't have this see this one
// instead"). Driven the way Android does it: the address is the app's first
// route on a cold start, and a pushRouteInformation message when it is open,
// under the same router set-up as templates/app_widget.dart.

import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:base_sdk/base_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _tasks = 'rokct:/tasks?from=launcher';

/// Every page that was drawn, in order, once per time it was put up.
final List<String> _drawn = <String>[];

class _Page extends StatefulWidget {
  const _Page(this.name);
  final String name;
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    _drawn.add(widget.name);
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(widget.name));
}

/// The start page: a while of its own, then home, as SplashPage does.
class _Splash extends StatefulWidget {
  const _Splash();
  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> {
  @override
  void initState() {
    super.initState();
    _drawn.add('splash');
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) AppHelpers.goHome(context);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('splash'));
}

/// A home with two tabs, as the Sticks app has.
class _Tabs extends StatefulWidget {
  const _Tabs(this.tab);
  final int tab;
  static _TabsState? up;
  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  late int tab = widget.tab;

  @override
  void initState() {
    super.initState();
    _drawn.add('home');
    _Tabs.up = this;
  }

  @override
  void dispose() {
    if (_Tabs.up == this) _Tabs.up = null;
    super.dispose();
  }

  void show(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('home tab $tab'));
}

class _Router extends RootStackRouter {
  _Router({this.withTasks = true});
  final bool withTasks;

  static AutoRoute _r(String path, Widget Function(RouteData d) page) =>
      AutoRoute(path: path, page: PageInfo('Page$path', builder: page));

  @override
  List<AutoRoute> get routes => <AutoRoute>[
        _r('/', (_) => const _Splash()),
        _r('/home', (d) => _Tabs(int.parse(d.queryParams.getString('tab', '0')))),
        _r('/other', (_) => const _Page('other')),
        if (withTasks) _r('/tasks', (_) => const _Page('shared tasks')),
        if (withTasks) _r('/tasks/run', (_) => const _Page('shared run')),
        _r('/login', (_) => const _Page('login')),
      ];
}

class _Routes implements AppRoutes {
  _Routes(this.router);
  final RootStackRouter router;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #replaceMainRoute) return router.replaceNamed<Object?>('/home');
    throw StateError('${invocation.memberName}');
  }
}

Future<_Router> _start(WidgetTester t, {String at = '/', bool withTasks = true, bool asked = true}) async {
  _drawn.clear();
  t.platformDispatcher.defaultRouteNameTestValue = at;
  addTearDown(t.platformDispatcher.clearDefaultRouteNameTestValue);
  final _Router r = _Router(withTasks: withTasks);
  RouteMemory.attach(r);
  AskedPage.attach(r);
  AppRoutes.I = _Routes(r);
  await t.pumpWidget(MaterialApp.router(
    routerDelegate: r.delegate(deepLinkBuilder: asked ? AskedPage.open : null),
    routeInformationParser: r.defaultRouteParser(deepLinkTransformer: asked ? AskedPage.readable : null),
  ));
  await t.pump();
  return r;
}

/// The app is open and the launcher (or a notification) opens it at [url].
Future<void> _ask(WidgetTester t, String url) async {
  await t.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(MethodCall('pushRouteInformation', <String, dynamic>{'location': url, 'state': null})),
    (_) {},
  );
  await t.pumpAndSettle();
}

/// As the Sticks app does it.
void _ownTasks() => AskedPage.own('/tasks', '/home?tab=1', onHome: () {
      _Tabs.up?.show(1);
      return _Tabs.up != null;
    });

void main() {
  final bool marketplace = AppConstants.enableMarketplace;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    AskedPage.reset();
    RouteMemory.reset();
    AppConstants.enableMarketplace = true;
  });
  tearDown(() => AppConstants.enableMarketplace = marketplace);

  group('an app with its own page for the job', () {
    testWidgets('started by the ask: home opens on it, the shared page is never drawn', (t) async {
      _ownTasks();
      final _Router r = await _start(t, at: _tasks);
      expect(find.text('splash'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('home tab 1'), findsOneWidget);
      expect(_drawn, <String>['splash', 'home']);
      expect(r.stack, hasLength(1), reason: 'back goes to the launcher');
    });

    testWidgets('already open: home turns to it, whatever was on top, again and again', (t) async {
      _ownTasks();
      final _Router r = await _start(t);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('home tab 0'), findsOneWidget);

      r.pushNamed<Object?>('/other');
      await t.pumpAndSettle();
      await _ask(t, _tasks);
      expect(find.text('home tab 1'), findsOneWidget);

      _Tabs.up!.show(0);
      await t.pump();
      await _ask(t, _tasks);
      expect(find.text('home tab 1'), findsOneWidget);
      expect(_drawn, <String>['splash', 'home', 'other'], reason: 'home stays the same one, no splash again');
      expect(r.stack, hasLength(1));
    });

    testWidgets('what lies under the page asked for goes there too', (t) async {
      _ownTasks();
      await _start(t);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      await _ask(t, 'rokct:/tasks/run?task=7&from=launcher');
      expect(find.text('home tab 1'), findsOneWidget);
      expect(_drawn, isNot(contains('shared run')));
    });

    testWidgets('nobody signed in: it opens after the sign-in', (t) async {
      _ownTasks();
      final _Router r = await _start(t);
      r.replaceNamed<Object?>('/login');
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await _ask(t, _tasks);
      expect(find.text('login'), findsOneWidget);
      AppHelpers.goHome(t.element(find.text('login')));
      await t.pumpAndSettle();
      expect(find.text('home tab 1'), findsOneWidget);
    });
  });

  group('an app that says nothing (the Manager app) opens the shared page', () {
    testWidgets('started by the ask: on top of home, and it stays', (t) async {
      final _Router r = await _start(t, at: _tasks);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('shared tasks'), findsOneWidget);
      expect(_drawn, <String>['splash', 'home', 'shared tasks']);
      expect(r.stack.map((p) => p.routeData.path), <String>['/home', '/tasks']);
      expect(r.topMatch.queryParams.getString('from'), 'launcher', reason: 'back on it returns to the launcher');
    });

    testWidgets('already open: on top of what is there, once', (t) async {
      final _Router r = await _start(t);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      await _ask(t, _tasks);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('shared tasks'), findsOneWidget);
      await _ask(t, _tasks);
      expect(r.stack.map((p) => p.routeData.path), <String>['/home', '/tasks']);
      expect(_drawn.where((d) => d == 'splash'), hasLength(1));
    });

    testWidgets('a notification address without our scheme does the same', (t) async {
      await _start(t);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      await _ask(t, '/other');
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('other'), findsOneWidget);
    });
  });

  group('an app without such a page opens its home', () {
    testWidgets('started by the ask', (t) async {
      await _start(t, at: _tasks, withTasks: false);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('home tab 0'), findsOneWidget);
    });

    testWidgets('already open', (t) async {
      final _Router r = await _start(t, withTasks: false);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      r.pushNamed<Object?>('/other');
      await t.pumpAndSettle();
      await _ask(t, _tasks);
      expect(find.text('home tab 0'), findsOneWidget);
    });
  });

  testWidgets('a link of another kind leaves the page that is open', (t) async {
    final _Router r = await _start(t);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    r.pushNamed<Object?>('/other');
    await t.pumpAndSettle();
    await _ask(t, 'usesticks://link-workspace?code=1');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);
    expect(_drawn.where((d) => d == 'splash'), hasLength(1));
  });

  testWidgets('a page kept from before does not come over the page asked for', (t) async {
    await LocalStorage.setJson(RouteMemory.storageKey, <String, dynamic>{'url': '/other', 'at': DateTime.now().toIso8601String()});
    _ownTasks();
    await _start(t, at: _tasks);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('home tab 1'), findsOneWidget);
    expect(_drawn, isNot(contains('other')));
  });

  testWidgets('why AskedPage: by itself the router starts the app again under the page, and home takes its place', (t) async {
    await _start(t, asked: false);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await _ask(t, _tasks);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('shared tasks'), findsNothing);
    expect(_drawn, <String>['splash', 'home', 'shared tasks', 'splash', 'home']);
  });

  test('every app shell asks AskedPage', () {
    final String shell = File('templates/app_widget.dart').readAsStringSync();
    expect(shell, contains('AskedPage.attach(_appRouter);'));
    expect(shell, contains('deepLinkBuilder: AskedPage.open'));
    expect(shell, contains('deepLinkTransformer: AskedPage.readable'));
  });
}
