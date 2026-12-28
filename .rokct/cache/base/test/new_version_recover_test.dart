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

import 'dart:convert';
import 'dart:io';

import 'package:base_sdk/src/presentation/components/new_version_sheet.dart';
import 'package:base_sdk/src/services/app_error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The update always has a way on (Ray 2026-12-21: "No update APK at that
/// path" on every tap of Install, so he had to download the app by hand).
/// A file that is missing, half there, refused or tried too often is downloaded
/// again by itself, once; if that copy fails too the app says so once, and
/// Try again opens the browser. The file also outlives a restart.

/// Android's download service: each download writes [content] into [apk],
/// unless [lose] says the file is gone by the time it is done.
class _Phone extends UpdateDownloads {
  _Phone(this.apk);
  final File apk;
  String content = 'whole';
  int lose = 0;
  int enqueued = 0;
  final removed = <int>[];

  @override
  Future<int?> enqueue(String url, String name, String title) async {
    enqueued++;
    if (lose > 0) {
      lose--;
      if (apk.existsSync()) apk.deleteSync();
    } else {
      apk.writeAsStringSync(content);
    }
    return enqueued;
  }

  @override
  Future<UpdateDownloadStatus> status(int id) async => UpdateDownloadStatus('done', path: apk.path);

  @override
  Future<void> remove(int id) async => removed.add(id);
}

/// A shell whose installer part is older: it has no download service.
class _OldShell extends UpdateDownloads {
  @override
  Future<int?> enqueue(String url, String name, String title) async => null;
  @override
  Future<UpdateDownloadStatus> status(int id) async => const UpdateDownloadStatus('gone');
  @override
  Future<void> remove(int id) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late File apk;
  late _Phone phone;
  late List<String> installs;
  late List<Uri> browser;
  late List<Map<String, dynamic>> reports;
  final realFetch = NewVersionDownload.fetch;

  const url = 'https://example.com/app-v1.2.48.apk';
  const size = 5; // 'whole'

  Future<String?> start() => NewVersionDownload.start(url, version: '1.2.48', size: size);

  /// The app closed and opened again: nothing in memory, the phone's
  /// storage as it was.
  Future<void> restart() async {
    NewVersionDownload.resetReady();
    NewVersionDownload.system = phone;
    await NewVersionDownload.resumeIfRunning();
    await NewVersionDownload.clearOld(dir: dir);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Sticks', packageName: 'x', version: '1.2.47', buildNumber: '1', buildSignature: '');
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    dir = Directory.systemTemp.createTempSync('upd');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    apk = File('${dir.path}/app-v1.2.48.apk');
    phone = _Phone(apk);
    NewVersionDownload.resetReady();
    NewVersionDownload.pollEvery = const Duration(milliseconds: 5);
    NewVersionDownload.system = phone;
    installs = [];
    browser = [];
    reports = [];
    // As the phone's side does: it only takes a file that is there.
    NewVersionSheet.installApk = (f) async {
      if (!f.existsSync()) throw PlatformException(code: 'bad_path', message: 'No update APK at that path');
      installs.add(f.readAsStringSync());
      return 'started';
    };
    NewVersionSheet.openInBrowser = (u) async {
      browser.add(u);
      return true;
    };
    AppErrorReporter.reset();
    AppErrorReporter.hubUrl = 'https://hub.example';
    AppErrorReporter.send = (_, body) async => reports.add(jsonDecode(body) as Map<String, dynamic>);
  });

  tearDown(() {
    NewVersionDownload.resetReady();
    NewVersionDownload.system = null;
    NewVersionDownload.fetch = realFetch;
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('download, then the installer opens', () async {
    expect(await start(), 'started');
    expect(phone.enqueued, 1);
    expect(installs, ['whole']);
    expect(reports, isEmpty);
  });

  test("Ray's case: Install with the file gone downloads it again and installs", () async {
    await start();
    apk.deleteSync(); // the phone cleared it
    expect(await NewVersionDownload.install(), 'started');
    expect(phone.enqueued, 2);
    expect(installs, ['whole', 'whole']);
    expect(NewVersionDownload.failed.value, isFalse);
    expect(reports, isEmpty, reason: 'put right by itself, so not an error');
  });

  test('gone the moment the download ends: downloaded again', () async {
    phone.lose = 1;
    expect(await start(), 'started');
    expect(phone.enqueued, 2);
    expect(reports, isEmpty);
  });

  test('half a file is never handed to the installer', () async {
    phone.content = 'who';
    NewVersionDownload.ready.addListener(() => phone.content = 'whole');
    expect(await start(), 'started');
    expect(phone.enqueued, 2);
    expect(installs, ['whole']);
  });

  test('the phone refuses the file: a fresh one is downloaded', () async {
    final good = NewVersionSheet.installApk!;
    var refusals = 1;
    NewVersionSheet.installApk = (f) async {
      if (refusals-- > 0) throw PlatformException(code: 'bad_apk');
      return good(f);
    };
    expect(await start(), 'started');
    expect(phone.enqueued, 2);
    expect(reports, isEmpty);
  });

  test('the fresh copy fails too: said once, reported once, then the browser', () async {
    NewVersionSheet.installApk = (_) async => throw PlatformException(code: 'bad_path', message: 'No update APK at that path');
    expect(await start(), isNull);
    expect(phone.enqueued, 2, reason: 'one fresh copy, no loop');
    expect(NewVersionDownload.failed.value, isTrue, reason: 'the nav and the sheet say so, with Try again');
    expect(NewVersionDownload.ready.value, isNull, reason: 'no Install that cannot work');
    expect(await NewVersionDownload.install(), isNull);
    expect(reports, hasLength(1));
    expect(await NewVersionDownload.retry(), 'browser');
    expect(browser, [Uri.parse(url)]);
    expect(NewVersionDownload.failed.value, isFalse);
    expect(phone.enqueued, 2);
  });

  test('no browser either: Try again starts from nothing', () async {
    final good = NewVersionSheet.installApk!;
    NewVersionSheet.installApk = (_) async => throw PlatformException(code: 'bad_path');
    NewVersionSheet.openInBrowser = (_) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
    await start();
    expect(await NewVersionDownload.retry(), isNull);
    expect(NewVersionDownload.failed.value, isTrue);
    NewVersionSheet.installApk = good;
    expect(await NewVersionDownload.retry(), 'started');
    expect(phone.enqueued, 3);
  });

  test('installer closed again and again: the same good file opens, with no new download', () async {
    await start();
    for (var i = 0; i < 4; i++) {
      expect(await NewVersionDownload.install(), 'started');
    }
    expect(phone.enqueued, 1, reason: 'closing the installer costs no data');
    expect(installs, List.filled(5, 'whole'));
    expect(reports, isEmpty);
  });

  test('installer closed before and after a restart of the app: still no new download', () async {
    await start();
    await NewVersionDownload.install();
    await restart();
    expect(await start(), 'started');
    expect(phone.enqueued, 1);
    expect(installs, hasLength(3));
  });

  test('opened five times and still the old app: a new copy, once, then the browser', () async {
    await start();
    for (var i = 0; i < 5; i++) {
      await NewVersionDownload.install();
    }
    expect(phone.enqueued, 2, reason: 'the sixth opening is of a new copy');
    expect(installs, hasLength(6));
    for (var i = 0; i < 5; i++) {
      await NewVersionDownload.install();
    }
    expect(phone.enqueued, 2, reason: 'one new copy, no loop');
    expect(NewVersionDownload.failed.value, isTrue);
    expect(await NewVersionDownload.retry(), 'browser');
  });

  test('damaged between two openings: the size or the phone says so, and a new copy comes', () async {
    await start();
    apk.writeAsStringSync('who');
    expect(await NewVersionDownload.install(), 'started');
    expect(phone.enqueued, 2);
    expect(installs, ['whole', 'whole']);
  });

  test('size not known: the third opening is of a new copy', () async {
    await NewVersionDownload.start(url, version: '1.2.48');
    await NewVersionDownload.install();
    expect(phone.enqueued, 1);
    expect(await NewVersionDownload.install(), 'started');
    expect(phone.enqueued, 2);
  });

  test('app closed before installing: the file is kept and installs without a download', () async {
    NewVersionSheet.installApk = (_) async => 'needs_permission';
    expect(await start(), 'needs_permission');
    await restart(); // Android can close the app when installs are allowed
    expect(apk.existsSync(), isTrue);
    expect(NewVersionDownload.ready.value?.path, apk.path);
    expect(NewVersionDownload.version, '1.2.48');
    NewVersionSheet.installApk = (_) async => 'started';
    expect(await start(), 'started');
    expect(phone.enqueued, 1);
  });

  test('app closed and the file cleared meanwhile: offered as new', () async {
    await start();
    apk.deleteSync();
    await restart();
    expect(NewVersionDownload.ready.value, isNull);
    expect(await start(), 'started');
    expect(phone.enqueued, 2);
  });

  test('after the update is installed the file goes', () async {
    await start();
    PackageInfo.setMockInitialValues(
        appName: 'Sticks', packageName: 'x', version: '1.2.48', buildNumber: '2', buildSignature: '');
    await restart();
    expect(NewVersionDownload.ready.value, isNull);
    expect(apk.existsSync(), isFalse);
  });

  test('a newer release drops the kept file of the older one', () async {
    await start();
    final old = File('${dir.path}/app-v1.2.48.apk');
    final newer = _Phone(File('${dir.path}/app-v1.2.49.apk'));
    NewVersionDownload.system = newer;
    expect(await NewVersionDownload.start('https://example.com/app-v1.2.49.apk', version: '1.2.49', size: 5), 'started');
    expect(old.existsSync(), isFalse);
    expect(NewVersionDownload.ready.value?.path, newer.apk.path);
  });

  test('cleaning up never takes the file a download is writing', () async {
    apk.writeAsStringSync('being written');
    NewVersionDownload.system = _OldShell();
    NewVersionDownload.fetch = (_, path, __, ___) async {
      await NewVersionDownload.clearOld(dir: dir);
      File(path).writeAsStringSync('whole');
    };
    expect(await start(), 'started');
    expect(installs, ['whole']);
  });

  group('a shell without the download service', () {
    setUp(() => NewVersionDownload.system = _OldShell());

    test('the app downloads it itself, and again when it is gone', () async {
      var fetched = 0;
      NewVersionDownload.fetch = (_, path, __, ___) async {
        fetched++;
        File(path).writeAsStringSync('whole');
      };
      expect(await start(), 'started');
      expect(dir.listSync().map((f) => f.uri.pathSegments.last), ['app-v1.2.48.apk']);
      apk.deleteSync();
      expect(await NewVersionDownload.install(), 'started');
      expect(fetched, 2);
      expect(reports, isEmpty);
    });

    test('the network drops half way: says so, keeps no half update, and can try again', () async {
      NewVersionDownload.fetch = (_, path, __, ___) async {
        File(path).writeAsStringSync('who');
        throw const SocketException('gone');
      };
      expect(await start(), isNull);
      expect(NewVersionDownload.failed.value, isTrue);
      expect(NewVersionDownload.ready.value, isNull);
      expect(apk.existsSync(), isFalse);
      NewVersionDownload.fetch = (_, path, __, ___) async => File(path).writeAsStringSync('whole');
      expect(await NewVersionDownload.retry(), 'started');
      expect(browser, isEmpty, reason: 'a dropped network is no reason to leave the app');
    });
  });
}
