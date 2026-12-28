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

// What Android may copy to the person's Google account (agent queue item 1098). The real copy, made on an emulator, is
// looked at by The-Rokct-Protocol tools/app_tests; this keeps the files in step.
void main() {
  const String main = 'templates/android/app/src/main';
  String read(String path) => File('$main/$path').readAsStringSync().replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
  final String bridge = read('kotlin/com/app/demo/RestoreCredentialBridge.kt');
  final String mark = RegExp(r'RESTORE_PREFS = "([^"]+)"').firstMatch(bridge)!.group(1)!;
  final String only = '<include domain="sharedpref" path="$mark.xml"/>';

  List<String> rules(String part) =>
      RegExp(r'<(?:include|exclude)\b[^>]*>').allMatches(part).map((RegExpMatch m) => m.group(0)!).toList();

  test('before Android 12 only the mark goes along', () {
    expect(rules(read('res/xml/backup_rules.xml')), <String>[only]);
  });

  test('from Android 12 on too, to the Google account and to the next phone', () {
    final String xml = read('res/xml/data_extraction_rules.xml');
    for (final String way in <String>['cloud-backup', 'device-transfer']) {
      final String? part = RegExp('<$way>([\\s\\S]*?)</$way>').firstMatch(xml)?.group(1);
      expect(part, isNotNull, reason: 'without <$way> Android copies everything');
      expect(rules(part!), <String>[only]);
    }
  });

  test('the mark is made at the first start, and the manifest names both files', () {
    final String register = bridge.substring(bridge.indexOf('fun register('));
    expect(register.substring(0, 160), contains('keepMark(activity)'));
    final String manifest = read('AndroidManifest.xml');
    for (final String line in <String>[
      'android:dataExtractionRules="@xml/data_extraction_rules"',
      'android:fullBackupContent="@xml/backup_rules"',
      'android:fullBackupOnly="true"',
      'android:backupAgent=".RokctBackupAgent"',
    ]) {
      expect(manifest, contains(line));
    }
  });
}
