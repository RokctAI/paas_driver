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

import 'package:base_sdk/src/services/sdk_access.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every SDK shows until the server answers, and on a failed ask', () async {
    final a = SdkAccess((cmd, body) async => throw Exception('offline'));
    expect(a.allows('tender'), isTrue);
    await a.refresh();
    expect(a.allows('tender'), isTrue);
  });

  test('the business list hides what its plan leaves out', () async {
    final asked = <String>[];
    final a = SdkAccess((cmd, body) async {
      asked.add(cmd);
      return {'message': {'sdks': ['crm', 'erp', 'projects']}};
    });
    await a.refresh();
    expect(asked, ['api.system.my_sdks']);
    expect(a.allows('projects'), isTrue);
    expect(a.allows('tender'), isFalse);
  });

  test('"*" means every SDK, and ensure asks only once', () async {
    var n = 0;
    final a = SdkAccess((cmd, body) async {
      n++;
      return {'sdks': '*'};
    });
    await a.ensure();
    await a.ensure();
    expect(n, 1);
    expect(a.allows('tender'), isTrue);
  });

  test('an account is a business until the server says that it is a person\'s own', () async {
    dynamic answer = {'sdks': '*'};
    final a = SdkAccess((cmd, body) async => answer is Exception ? throw answer as Exception : answer);
    expect(a.personal.value, isFalse);
    await a.refresh();
    expect(a.personal.value, isFalse, reason: 'an older server says nothing of it');
    answer = {'message': {'sdks': ['projects'], 'personal': true}};
    await a.refresh();
    expect(a.personal.value, isTrue);
    answer = Exception('offline');
    await a.refresh();
    expect(a.personal.value, isTrue, reason: 'no answer changes nothing');
    answer = {'sdks': '*', 'personal': false};
    await a.refresh();
    expect(a.personal.value, isFalse, reason: 'signed in to a business');
  });

  test('a failed ask keeps the list it had', () async {
    var fail = false;
    final a = SdkAccess((cmd, body) async {
      if (fail) throw Exception('offline');
      return {'sdks': ['projects']};
    });
    await a.refresh();
    fail = true;
    await a.refresh();
    expect(a.allows('projects'), isTrue);
    expect(a.allows('tender'), isFalse);
  });

  test('asks that come while one is reading share it', () async {
    var n = 0;
    final a = SdkAccess((cmd, body) async {
      n++;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return {'sdks': ['tender']};
    });
    await Future.wait([a.refresh(), a.refresh(), a.ensure()]);
    expect(n, 1);
    expect(a.allows('tender'), isTrue);
  });
}
