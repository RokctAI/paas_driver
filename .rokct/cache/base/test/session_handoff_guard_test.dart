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

/// Another app must not hand over a sign-in (queue item 423). An app that uses
/// rokct.permission.SESSION_HANDOFF without defining it asks whose it is first.
void main() {
  const main = 'templates/android/app/src/main';
  const kotlin = '$main/kotlin/com/app/demo';

  test('the hand-off is read only after the check that the permission is ours', () {
    final code = File('$kotlin/SessionHandoffActivity.kt').readAsStringSync();
    final check = code.indexOf('if (savedInstanceState == null && SessionHandoffBridge.guardIsOurs(this))');
    expect(check, isNonNegative);
    expect(check, lessThan(code.indexOf('SessionHandoffBridge.deliver(')));
  });

  test('the check fails closed: a definer that is missing or hidden is refused', () {
    final code = File('$kotlin/SessionHandoffBridge.kt').readAsStringSync();
    final from = code.indexOf('fun guardIsOurs(');
    expect(from, isNonNegative);
    final body = code.substring(from, code.indexOf('\n    }\n', from));
    expect(body, contains('PackageManager.SIGNATURE_MATCH'));
    expect(body.substring(body.indexOf('catch (e: Exception)')), contains('false'));
  });

  test('the app template defines the permission and can see our other apps', () {
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
    expect(manifest, contains('<permission android:name="rokct.permission.SESSION_HANDOFF" android:protectionLevel="signature"/>'));
    final queries = manifest.substring(manifest.indexOf('<queries>'), manifest.indexOf('</queries>'));
    expect(queries, contains('rokct.intent.action.SESSION_HANDOFF'));
  });
}
