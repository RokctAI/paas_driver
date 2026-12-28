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

import 'package:flutter_test/flutter_test.dart';

// No app tells Google who opens it (Ray 2026-12-27, agent queue item 1098). Whether a part of Google that counts comes in
// with something else is looked at in the built app, by The-Rokct-Protocol tools/app_tests; this keeps the template clean.
void main() {
  test('the Android build asks for no part of Google that counts who opens the app', () {
    final String gradle = File('templates/android/app/build.gradle').readAsStringSync().replaceAll(RegExp(r'//.*'), '');
    expect(gradle, contains('androidx.credentials:credentials'), reason: 'this is the file with the parts');
    for (final String part in <String>['firebase-analytics', 'firebase-inappmessaging', 'firebase-crashlytics', 'firebase-perf', 'measurement']) {
      expect(gradle, isNot(contains(part)));
    }
  });

  // The part comes with auth_sdk's sign-in, which no app offers today. Switching its counting off alone isn't enough: it would
  // still ask Facebook for its settings at every start, and those can switch the counting on again.
  test("Facebook's part doesn't start with the app, and its counting is off (agent queue item 1164)", () {
    final String manifest = File('templates/android/app/src/main/AndroidManifest.xml').readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
    expect(manifest, contains('android:name="com.facebook.internal.FacebookInitProvider" '
        'android:authorities="\${applicationId}.FacebookInitProvider" tools:node="remove"/>'));
    for (final String part in <String>['AutoLogAppEventsEnabled', 'AdvertiserIDCollectionEnabled']) {
      expect(manifest, contains('android:name="com.facebook.sdk.$part" android:value="false"/>'));
    }
  });
}
