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

// Where the hub's own cmds answer (queue items 120 and 156): before the
// one-site switch the platform address has no api.platform.hub and the hub
// stays at the base URL's origin; after it, apps send them to Sticks
// Platforms. Moved here from the Sticks app's hub_address_test.

import 'package:base_sdk/base_sdk.dart' show PlatformHub;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<(String, String)> asked;
  late Object? Function(String origin) answer;
  const base = 'https://platform.usesticks.com/sticks-engine';

  setUp(() {
    PlatformHub.forget();
    asked = [];
    PlatformHub.ask = (origin, cmd) async {
      asked.add((origin, cmd));
      final a = answer(origin);
      if (a is Exception) throw a;
      return a;
    };
  });

  test('the origin drops the path', () {
    expect(PlatformHub.origin(base), 'https://platform.usesticks.com');
  });

  test('before the switch the cmd is not found and the hub stays at the origin', () async {
    answer = (_) => Exception('404 not found');
    expect(await PlatformHub.address(base), 'https://platform.usesticks.com');
    expect(await PlatformHub.address(base), 'https://platform.usesticks.com');
    expect(asked, [
      ('https://platform.usesticks.com', 'api.platform.hub'),
      ('https://platform.usesticks.com', 'api.platform.hub'),
    ]); // a miss is not kept, so a running app finds the switch
  });

  test('after the switch the hub is Sticks Platforms, asked once', () async {
    answer = (_) => {
          'message': {'site': 'https://sp.usesticks.com'}
        };
    expect(await PlatformHub.address(base), 'https://sp.usesticks.com');
    expect(await PlatformHub.address(base), 'https://sp.usesticks.com');
    expect(asked.length, 1);
  });

  test('only an https address under the same parent domain is taken', () async {
    for (final site in [
      'http://sp.usesticks.com',
      'https://evil.example',
      'https://usesticks.com.evil.example',
      'https://evilusesticks.com',
      '',
    ]) {
      PlatformHub.forget();
      answer = (_) => {'site': site};
      expect(await PlatformHub.address(base), 'https://platform.usesticks.com', reason: site);
    }
    expect(PlatformHub.sameParent('https://platform.usesticks.com', 'https://sp.usesticks.com/x'),
        'https://sp.usesticks.com');
  });
}
