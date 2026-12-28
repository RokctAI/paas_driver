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

// The business picker every app shares (queue item 157).

import 'package:flutter_test/flutter_test.dart';
import 'package:users_sdk/users_sdk.dart';

const _platform = {
  'spaces': [
    {'space': 'sticks-platforms', 'name': 'Sticks Platforms', 'current': false},
    {'space': 'acme', 'name': '', 'current': false},
  ],
};

BusinessPicker _picker(dynamic reply, {List<String>? cmds}) => BusinessPicker(call: (cmd, payload) async {
      cmds?.add(cmd);
      if (reply is Exception) throw reply;
      return reply;
    });

void main() {
  test('reads the list bare or under message; a row with no name shows its space', () {
    final rows = BusinessPicker.fromReply({'message': _platform});
    expect(rows.map((b) => b.space), ['sticks-platforms', 'acme']);
    expect(rows.map((b) => b.name), ['Sticks Platforms', 'acme']);
    expect(BusinessPicker.fromReply(_platform).length, 2);
    expect(BusinessPicker.fromReply({'message': {'status': 'error'}}), isEmpty);
    expect(BusinessPicker.fromReply({'spaces': [{'space': ' ', 'name': 'x'}, 'junk']}), isEmpty);
  });

  test('asks api.platform.spaces, and answers nothing when the call fails', () async {
    final cmds = <String>[];
    expect((await _picker(_platform, cmds: cmds).list()).length, 2);
    expect(cmds, ['api.platform.spaces']);
    expect(await _picker(Exception('no such cmd')).list(), isEmpty);
  });

  test('at the platform address the administrator works in the first business, or the one kept', () async {
    final seen = <String?>[];
    final p = _picker(_platform)..onSpace = seen.add;
    await p.load();
    expect(p.businesses.value.map((b) => b.space), ['sticks-platforms', 'acme']);
    expect(p.space, 'sticks-platforms');

    final kept = _picker(_platform)..space = 'acme';
    await kept.load();
    expect(kept.space, 'acme');

    final gone = _picker(_platform)..space = 'old';
    await gone.load();
    expect(gone.space, 'sticks-platforms');
    expect(seen, ['sticks-platforms']);
  });

  test('at a business address, or with no list, there is nothing to pick', () async {
    final here = _picker({
      'spaces': [
        {'space': 'acme', 'name': 'Acme', 'current': true},
      ],
    })
      ..space = 'acme';
    await here.load();
    expect(here.businesses.value, isEmpty);
    expect(here.space, isNull);

    final none = _picker({'spaces': []})..space = 'acme';
    await none.load();
    expect(none.businesses.value, isEmpty);
    expect(none.space, isNull);
  });

  test('a list that cannot be read now forgets nothing', () async {
    var online = false;
    final seen = <String?>[];
    final p = BusinessPicker(call: (cmd, payload) async => online ? _platform : throw Exception('no connection'))
      ..space = 'acme'
      ..onSpace = seen.add;
    await p.load();
    expect(p.space, 'acme');
    expect(seen, isEmpty);
    expect(p.businesses.value, isEmpty);

    online = true;
    await p.load();
    expect(p.space, 'acme');
    expect(p.businesses.value, hasLength(2));

    online = false;
    await p.load();
    expect(p.businesses.value, hasLength(2));
  });

  test('picking renews the session; a failed renewal keeps the business from before', () async {
    final p = _picker(_platform);
    await p.load();
    var renewed = 0;
    expect(await p.pick('acme', () async => renewed++), isTrue);
    expect(p.space, 'acme');
    expect(renewed, 1);

    expect(await p.pick('acme', () async => renewed++), isFalse); // already there
    expect(await p.pick('elsewhere', () async => renewed++), isFalse); // not listed
    expect(renewed, 1);

    await expectLater(p.pick('sticks-platforms', () async => throw StateError('offline')), throwsStateError);
    expect(p.space, 'acme');
  });

  test('clear forgets the list and the business', () async {
    final p = _picker(_platform);
    await p.load();
    p.clear();
    expect(p.businesses.value, isEmpty);
    expect(p.space, isNull);
  });
}
