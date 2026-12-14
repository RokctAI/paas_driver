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

import 'dart:io';

import 'package:base_sdk/src/presentation/components/new_version_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// After Android's "allow installs from this app" page, coming back installs
/// the kept file by itself, once (Ray, 2026-12-12: "when I went back
/// nothing happened").
void main() {
  late List<String> answers;
  late int calls;

  setUp(() {
    calls = 0;
    NewVersionDownload.resetReady();
    NewVersionDownload.ready.value = File('${Directory.systemTemp.path}/app-test.apk');
    NewVersionSheet.installApk = (_) async {
      calls++;
      return answers.isEmpty ? 'started' : answers.removeAt(0);
    };
  });

  tearDown(NewVersionDownload.resetReady);

  Future<void> resume(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
  }

  testWidgets('allowing installs then coming back opens the installer', (t) async {
    await t.pumpWidget(const SizedBox());
    answers = ['needs_permission', 'started'];
    expect(await NewVersionDownload.install(), 'needs_permission');
    expect(calls, 1);
    await resume(t);
    expect(calls, 2);
    await resume(t);
    expect(calls, 2, reason: 'only one retry per permission prompt');
  });

  testWidgets('still not allowed: no loop back to the settings page', (t) async {
    await t.pumpWidget(const SizedBox());
    answers = ['needs_permission', 'needs_permission'];
    await NewVersionDownload.install();
    await resume(t);
    await resume(t);
    expect(calls, 2);
    expect(NewVersionDownload.ready.value, isNotNull, reason: 'the nav keeps Install');
  });

  testWidgets('a started install needs no retry on resume', (t) async {
    await t.pumpWidget(const SizedBox());
    answers = ['started'];
    await NewVersionDownload.install();
    await resume(t);
    expect(calls, 1);
  });

  test('old update files are cleared, the held one is kept', () async {
    final d = await Directory.systemTemp.createTemp('upd');
    final old = File('${d.path}/app-v1.2.26.apk')..writeAsStringSync('x');
    final held = File('${d.path}/app-v1.2.27.apk')..writeAsStringSync('x');
    final other = File('${d.path}/notes.txt')..writeAsStringSync('x');
    NewVersionDownload.ready.value = held;
    await NewVersionDownload.clearOld(dir: d);
    expect(old.existsSync(), isFalse);
    expect(held.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);
    await d.delete(recursive: true);
  });
}
