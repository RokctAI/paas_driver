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

import 'package:desktop_sdk/desktop_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _start() => DesktopTray.instance.start(
      icon: 'packages/some_sdk/lib/assets/tray/app.ico',
      tooltip: 'App',
      openLabel: 'Open App',
      quitLabel: 'Quit',
    );

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('the tray is for Windows only, so starting it elsewhere does nothing', () async {
    expect(DesktopTray.supported, isFalse); // the test host is not Windows
    await _start(); // must not throw or touch a plugin
    expect(DesktopTray.instance.started, isFalse);
  });

  test('only Windows gets a tray', () {
    for (final p in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = p;
      expect(DesktopTray.supported, p == TargetPlatform.windows, reason: '$p');
    }
  });

  test('on Windows a tray that cannot start leaves the window closing normally', () async {
    // No plugin answers in a test, so every tray call fails: start must
    // swallow it and report the tray as not started.
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await _start();
    expect(DesktopTray.instance.started, isFalse);
  });

  test('closing the window hides it and runs onHide, whose failure does no harm', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final calls = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in ['tray_manager', 'window_manager']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (c) async {
        calls.add('$name.${c.method}');
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(MethodChannel(name), null));
    }
    var hides = 0;
    await DesktopTray.instance.start(
      icon: 'packages/some_sdk/lib/assets/tray/app.ico',
      tooltip: 'App',
      openLabel: 'Open App',
      quitLabel: 'Quit',
      onHide: () async {
        hides++;
        throw StateError('offline');
      },
    );
    expect(DesktopTray.instance.started, isTrue);
    expect(calls, contains('window_manager.setPreventClose'));
    DesktopTray.instance.onWindowClose();
    await pumpEventQueue();
    expect(calls, contains('window_manager.hide'));
    expect(hides, 1);
  });

  test('the menu keys are the ones the click handler reads', () {
    expect(DesktopTray.openKey, 'open');
    expect(DesktopTray.quitKey, 'quit');
  });
}
