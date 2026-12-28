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

// The server keeps its moments in UTC and sends them without saying so. Made at
// ten in Musina is 08:00 there, and must read ten (queue item 550).

import 'package:base_sdk/src/models/response/global_settings_response.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/stored_time.dart';
import 'package:delivery_sdk/src/driver/presentation/deposit/deposit_grammar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await LocalStorage.setSettingsList(
        [SettingsData(key: StoredTime.offsetsKey, value: '0:120')]);
  });

  test('a cash-in reads on the business\'s own clock and day', () {
    // Half past midnight on the 23rd in Musina.
    final now = DateTime.utc(2026, 12, 22, 22, 30);
    String when(String text) => describeWhen(StoredTime.moment(text)!, now);
    expect(when('2026-12-22 22:05:00'), endsWith(' 00:05'));
    expect(when('2026-12-22 22:05:00').toLowerCase(), startsWith('today'));
    expect(when('2026-12-22 21:55:00').toLowerCase(), startsWith('yesterday'));
    expect(when('2026-12-22 21:55:00'), endsWith(' 23:55'));
  });
}
