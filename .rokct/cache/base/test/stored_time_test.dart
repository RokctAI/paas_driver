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

// A stored moment comes from the server on its own clock, UTC, without saying
// so. Every app reads it with StoredTime and shows it on the business's wall
// (queue item 550). Runs the same on a phone in any time zone.

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/handlers/token_refresh_service.dart';
import 'package:base_sdk/src/models/data/notification_data.dart';
import 'package:base_sdk/src/models/response/global_settings_response.dart';
import 'package:base_sdk/src/models/response/multi_gallery_upload_response.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/stored_time.dart';

/// What the server sends for a business in Musina, New York and London.
const String musina = '1609459200:120';
const String newYork = '1772953200:-240,1793512800:-300';
const String london = '1774746000:60,1792890000:0';

Future<void> business(String? offsets) => LocalStorage.setSettingsList([
      SettingsData(key: 'title', value: 'Acme'),
      if (offsets != null)
        SettingsData(key: StoredTime.offsetsKey, value: offsets),
    ]);

String shown(Object? value) =>
    DateFormat('yyyy-MM-dd HH:mm').format(StoredTime.wallOf(value)!);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  group('the moment itself', () {
    test('a time that names no zone is the server\'s, UTC', () {
      for (final String text in [
        '2026-12-22 08:00:00',
        '2026-12-22 08:00:00.000000',
        '2026-12-22T08:00:00',
      ]) {
        expect(StoredTime.moment(text)!.toUtc(), DateTime.utc(2026, 12, 22, 8),
            reason: text);
      }
    });

    test('a time that names its zone is taken at its word', () {
      for (final String text in [
        '2026-12-22T08:00:00Z',
        '2026-12-22T10:00:00+02:00',
        '2026-12-22 03:00:00-05:00',
      ]) {
        expect(StoredTime.moment(text)!.toUtc(), DateTime.utc(2026, 12, 22, 8),
            reason: text);
      }
    });

    test('a day without a time stays that day', () {
      expect(StoredTime.moment('2026-12-22'), DateTime(2026, 12, 22));
      expect(StoredTime.moment('20261222'), DateTime(2026, 12, 22));
    });

    test('what is no time gives nothing', () {
      for (final Object? value in [null, '', 'soon', 0]) {
        expect(StoredTime.moment(value), isNull, reason: '$value');
      }
    });

    test('how long ago is counted from the right moment', () {
      final String text = DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 5))
          .toIso8601String()
          .replaceAll('Z', '');
      expect(DateTime.now().difference(StoredTime.moment(text)!).inMinutes, 5);
    });
  });

  group('on the business\'s wall', () {
    test('ten in the morning in Musina reads ten', () async {
      await business(musina);
      expect(shown('2026-12-22 08:00:00'), '2026-12-22 10:00');
    });

    test('just after midnight is the new day, just before it the old', () async {
      await business(musina);
      expect(shown('2026-12-22 21:59:59'), '2026-12-22 23:59');
      expect(shown('2026-12-22 22:00:00'), '2026-12-23 00:00');
      expect(shown('2026-12-31 22:30:00'), '2027-01-01 00:30');
    });

    test('a business in New York sees its own day, wherever the phone is',
        () async {
      await business(newYork);
      expect(shown('2026-12-23 03:00:00'), '2026-12-22 22:00');
    });

    test('summer time: the hour the clocks go forward and back', () async {
      await business(newYork);
      expect(shown('2026-03-08 07:00:00'), '2026-03-08 03:00');
      expect(shown('2026-07-01 12:00:00'), '2026-07-01 08:00');
      expect(shown('2026-11-01 05:59:00'), '2026-11-01 01:59');
      expect(shown('2026-11-01 06:00:00'), '2026-11-01 01:00');
      await business(london);
      expect(shown('2026-07-01 23:30:00'), '2026-07-02 00:30');
      expect(shown('2026-12-22 23:30:00'), '2026-12-22 23:30');
    });

    test('an hour the phone\'s own summer time skips is not moved', () async {
      await business(musina);
      expect(shown('2026-03-08 00:30:00'), '2026-03-08 02:30'); // New York
      expect(shown('2026-03-28 23:30:00'), '2026-03-29 01:30'); // London
    });

    test('a day without a time stays that day', () async {
      for (final String zone in [musina, newYork, london]) {
        await business(zone);
        expect(shown('2026-12-22'), '2026-12-22 00:00', reason: zone);
      }
    });

    test('a server that doesn\'t send its clock yet: the phone\'s own',
        () async {
      for (final String? text in [null, '', 'soon', '1609459200']) {
        await business(text);
        final DateTime at = DateTime.utc(2026, 12, 22, 8).toLocal();
        final DateTime wall = StoredTime.wallOf('2026-12-22 08:00:00')!;
        expect([wall.day, wall.hour, wall.minute], [at.day, at.hour, at.minute],
            reason: '$text');
      }
    });

    test('today and yesterday are the business\'s', () async {
      await business(musina);
      final DateTime now = StoredTime.wallNow();
      expect(
          now.difference(DateTime.now().toUtc().add(const Duration(hours: 2))),
          lessThan(const Duration(seconds: 5)));
      expect(
          StoredTime.sameDay(StoredTime.wallOf('2026-12-22 22:00:00')!,
              StoredTime.wallOf('2026-12-22 21:59:00')!),
          isFalse);
    });
  });

  group('made at ten in Musina, read as ten', () {
    setUp(() => business(musina));

    String wall(DateTime? at) => DateFormat('HH:mm').format(StoredTime.wall(at!));

    test('a message', () {
      final message = NotificationsModel.fromJson(
          {'id': 1, 'created_at': '2026-12-22 08:00:00'});
      expect(wall(message.createdAt), '10:00');
    });

    test('a file sent in', () {
      final file = MultiGalleryUploadResponse.fromJson(
          {'timestamp': '2026-12-22 08:00:00.123456'});
      expect(wall(file.timestamp), '10:00');
    });

    test('and again after the phone kept it', () {
      final kept = NotificationsModel.fromJson(NotificationsModel.fromJson(
              {'id': 1, 'created_at': '2026-12-22 08:00:00'})
          .toJson());
      expect(wall(kept.createdAt), '10:00');
    });
  });

  group('a sign-in\'s end', () {
    String inMinutes(int minutes) => DateTime.now()
        .toUtc()
        .add(Duration(minutes: minutes))
        .toIso8601String()
        .replaceAll('Z', '');

    test('is read on the server\'s clock, not two hours early', () async {
      await LocalStorage.setTokenExpiry(inMinutes(30));
      expect(TokenRefreshService.isAccessTokenExpired(), isFalse);
      await LocalStorage.setTokenExpiry(inMinutes(-1));
      expect(TokenRefreshService.isAccessTokenExpired(), isTrue);
    });
  });
}
