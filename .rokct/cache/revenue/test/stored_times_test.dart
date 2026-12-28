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
import 'package:revenue_sdk/src/common/infrastructure/models/response/payout_request_record.dart';
import 'package:revenue_sdk/src/common/infrastructure/models/response/wallet_movement.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await LocalStorage.setSettingsList(
        [SettingsData(key: StoredTime.offsetsKey, value: '0:120')]);
  });

  test('a payout asked for at ten reads ten', () {
    final payout = PayoutRequestRecord.fromJson(
        {'id': 'P-1', 'amount': 100, 'requested_at': '2026-12-22 08:00:00'});
    expect(StoredTime.wall(payout.requestedAt!),
        DateTime.utc(2026, 12, 22, 10));
  });

  test('money moved just after midnight is the new day\'s', () {
    final row = WalletMovement.fromJson(
        {'name': 'W-1', 'amount': 5, 'creation': '2026-12-22 22:10:00'});
    expect(StoredTime.wall(row.at!), DateTime.utc(2026, 12, 23, 0, 10));
  });
}
