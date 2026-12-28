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
import 'package:shared_preferences/shared_preferences.dart';

/// On Android the update downloads in the system's download service, so it
/// keeps going when the app is left or closed and shows its own progress
/// notification (Ray 2026-12-18). Its id is kept, so the next start of the
/// app shows the download again.
class _Fake extends UpdateDownloads {
  _Fake(this.answers);
  List<UpdateDownloadStatus> answers;
  final removed = <int>[];
  String? title;
  int enqueued = 0;

  @override
  Future<int?> enqueue(String url, String name, String title) async {
    enqueued++;
    this.title = title;
    return 7;
  }

  @override
  Future<UpdateDownloadStatus> status(int id) async => answers.length > 1 ? answers.removeAt(0) : answers.first;

  @override
  Future<void> remove(int id) async => removed.add(id);
}

void main() {
  late File apk;
  late int installs;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NewVersionDownload.resetReady();
    NewVersionDownload.pollEvery = const Duration(milliseconds: 10);
    apk = File('${Directory.systemTemp.path}/app-v9.9.9.apk')..writeAsStringSync('x');
    installs = 0;
    NewVersionSheet.installApk = (_) async {
      installs++;
      return 'started';
    };
  });

  tearDown(() {
    NewVersionDownload.resetReady();
    NewVersionDownload.system = null;
  });

  const url = 'https://example.com/app-v9.9.9.apk';

  testWidgets('progress follows the system download, then the installer opens', (t) async {
    final fake = _Fake([
      const UpdateDownloadStatus('running', got: 10, total: 100),
      const UpdateDownloadStatus('paused', got: 40, total: 100),
    ]);
    NewVersionDownload.system = fake;
    late Future<String?> answer;
    await t.runAsync(() async {
      answer = NewVersionDownload.start(url, version: '9.9.9');
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    expect(NewVersionDownload.running, isTrue);
    expect(NewVersionDownload.progress.value, 0.4, reason: 'waiting for the network keeps the line');
    expect(fake.title, contains('9.9.9'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('update_download.id'), 7, reason: 'kept for the next start');
    fake.answers = [UpdateDownloadStatus('done', got: 100, total: 100, path: apk.path)];
    await t.runAsync(() async {
      expect(await answer, 'started');
    });
    expect(installs, 1);
    expect(NewVersionDownload.running, isFalse);
    expect(NewVersionDownload.progress.value, isNull);
    expect(NewVersionDownload.ready.value?.path, apk.path);
    expect(prefs.getInt('update_download.id'), isNull);
  });

  testWidgets('a download still running when the app was closed shows again', (t) async {
    SharedPreferences.setMockInitialValues({
      'update_download.id': 7,
      'update_download.url': url,
      'update_download.version': '9.9.9',
    });
    final fake = _Fake([const UpdateDownloadStatus('running', got: 30, total: 100)]);
    NewVersionDownload.system = fake;
    await t.runAsync(() async {
      await NewVersionDownload.resumeIfRunning();
      await Future<void>.delayed(const Duration(milliseconds: 40));
    });
    expect(fake.enqueued, 0, reason: 'not downloaded a second time');
    expect(NewVersionDownload.running, isTrue);
    expect(NewVersionDownload.version, '9.9.9');
    expect(NewVersionDownload.progress.value, 0.3);
    NewVersionDownload.cancel();
    expect(fake.removed, [7]);
    expect(NewVersionDownload.progress.value, isNull);
  });

  testWidgets('a failed download says so and can start again', (t) async {
    final fake = _Fake([const UpdateDownloadStatus('failed')]);
    NewVersionDownload.system = fake;
    await t.runAsync(() async {
      expect(await NewVersionDownload.start(url, version: '9.9.9'), isNull);
    });
    expect(NewVersionDownload.failed.value, isTrue);
    expect(fake.removed, [7], reason: 'the half file goes with it');
    fake.answers = [UpdateDownloadStatus('done', path: apk.path)];
    await t.runAsync(() async {
      expect(await NewVersionDownload.retry(), 'started');
    });
    expect(fake.enqueued, 2);
    expect(NewVersionDownload.failed.value, isFalse);
  });

  testWidgets('finished while away: the installer opens on coming back', (t) async {
    final fake = _Fake([UpdateDownloadStatus('done', path: apk.path)]);
    NewVersionDownload.system = fake;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.runAsync(() async {
      expect(await NewVersionDownload.start(url, version: '9.9.9'), isNull);
    });
    expect(installs, 0, reason: 'Android blocks the installer from the background');
    expect(NewVersionDownload.ready.value, isNotNull, reason: 'the nav shows Install meanwhile');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    expect(installs, 1);
  });
}
