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
import 'package:flutter_test/flutter_test.dart';
import 'package:orders_sdk/src/manager/infrastructure/models/data/load_data.dart';
import 'package:orders_sdk/src/manager/presentation/board/order_clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await LocalStorage.setSettingsList(
        [SettingsData(key: StoredTime.offsetsKey, value: '0:120')]);
  });

  test('an order that came in at ten reads ten on the board', () {
    expect(
        OrderClock.range(StoredTime.moment('2026-12-22 08:00:00')!,
            StoredTime.moment('2026-12-22 08:09:00')!),
        '10:00am - 10:09am');
  });

  test('just before and just after midnight', () {
    expect(
        OrderClock.range(StoredTime.moment('2026-12-22 21:59:00')!,
            StoredTime.moment('2026-12-22 22:01:00')!),
        '11:59pm - 12:01am');
  });

  test('a load is given out and closed at the moments the server stored', () {
    final load = LoadData.fromJson({
      'id': 'L-1',
      'created_at': '2026-12-22 08:00:00',
      'closed_at': '2026-12-22T14:30:00Z',
    });
    expect(load.createdAt!.toUtc(), DateTime.utc(2026, 12, 22, 8));
    expect(load.closedAt!.toUtc(), DateTime.utc(2026, 12, 22, 14, 30));
  });
}
