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

import 'package:base_sdk/src/services/new_version.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> release(String tag, {bool pre = false}) => {
      'tag_name': tag,
      'prerelease': pre,
      'html_url': 'https://github.com/o/r/releases/tag/$tag',
      'body': 'Fixes',
      'assets': [
        {'name': 'app-debug-$tag.apk', 'browser_download_url': 'https://x/debug.apk'},
        {'name': 'app-$tag.apk', 'browser_download_url': 'https://x/app.apk'},
        {'name': 'sticks-windows-setup-$tag.exe', 'browser_download_url': 'https://x/setup.exe'},
      ],
    };

void main() {
  tearDown(NewVersionCheck.reset);

  test('compare', () {
    expect(NewVersionCheck.compare('v1.2.13', '1.2.9'), 1);
    expect(NewVersionCheck.compare('1.2', '1.2.0+5'), 0);
    expect(NewVersionCheck.compare('1.2.13', '1.3.0'), -1);
  });

  test('install source', () {
    expect(NewVersionCheck.sourceFor(platform: 'android', installer: 'com.android.vending'), InstallSource.store);
    expect(NewVersionCheck.sourceFor(platform: 'android', installer: null), InstallSource.repo);
    expect(NewVersionCheck.sourceFor(platform: 'android', installer: 'com.google.android.packageinstaller'), InstallSource.repo);
    expect(NewVersionCheck.sourceFor(platform: 'windows', executable: r'C:\Program Files\WindowsApps\Sticks\sticks.exe'), InstallSource.store);
    expect(NewVersionCheck.sourceFor(platform: 'windows', executable: r'C:\Program Files\Sticks\sticks.exe'), InstallSource.repo);
  });

  test('decide picks the platform download', () {
    expect(NewVersionCheck.decide(release('v1.2.14'), current: '1.2.13', platform: 'android')!.url, 'https://x/app.apk');
    expect(NewVersionCheck.decide(release('v1.2.14'), current: '1.2.13', platform: 'windows')!.url, 'https://x/setup.exe');
    expect(NewVersionCheck.decide(release('v1.2.14'), current: '1.2.13', platform: 'linux')!.url, contains('releases/tag'));
    expect(NewVersionCheck.decide(release('v1.2.13'), current: '1.2.13', platform: 'android'), isNull);
    expect(NewVersionCheck.decide(release('v1.2.14', pre: true), current: '1.2.13', platform: 'android'), isNull);
  });

  test('the file size comes along, and only a plain .apk name is taken', () {
    // GitHub lists files by name, so `app-1.2.48.APK` comes first. Versions
    // up to 1.2.47 take it and open it in the browser; from here on the app
    // installs `app-v1.2.48.apk` itself.
    final r = {
      ...release('v1.2.48'),
      'assets': [
        {'name': 'app-1.2.48.APK', 'browser_download_url': 'https://x/app-1.2.48.APK', 'size': 5},
        {'name': 'app-debug-v1.2.48.apk', 'browser_download_url': 'https://x/app-debug-v1.2.48.apk', 'size': 9},
        {'name': 'app-v1.2.48.apk', 'browser_download_url': 'https://x/app-v1.2.48.apk', 'size': 5},
        {'name': 'sticks-windows-setup-v1.2.48.exe', 'browser_download_url': 'https://x/setup.exe'},
      ],
    };
    final android = NewVersionCheck.decide(r, current: '1.2.47', platform: 'android')!;
    expect(android.url, 'https://x/app-v1.2.48.apk');
    expect(android.size, 5);
    final windows = NewVersionCheck.decide(r, current: '1.2.47', platform: 'windows')!;
    expect(windows.url, 'https://x/setup.exe');
    expect(windows.size, isNull);
  });

  test('check: repo install gets offer, store install does not', () async {
    NewVersionCheck.platform = () => 'android';
    NewVersionCheck.client = MockClient((_) async => http.Response(jsonEncode(release('v1.2.14')), 200));
    NewVersionCheck.identity = () async => (version: '1.2.13', installer: null);
    expect((await NewVersionCheck.check(repo: 'o/r'))!.version, '1.2.14');
    NewVersionCheck.identity = () async => (version: '1.2.13', installer: 'com.android.vending');
    expect(await NewVersionCheck.check(repo: 'o/r'), isNull);
    expect(await NewVersionCheck.check(repo: ''), isNull);
  });

  test('check fails quiet', () async {
    NewVersionCheck.platform = () => 'android';
    NewVersionCheck.identity = () async => (version: '1.2.13', installer: null);
    NewVersionCheck.client = MockClient((_) async => http.Response('nope', 500));
    expect(await NewVersionCheck.check(repo: 'o/r'), isNull);
  });
}
