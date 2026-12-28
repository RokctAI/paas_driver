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

import 'package:base_sdk/src/services/local_storage.dart';

/// The times the server sends, read one way in every app (queue item 550).
///
/// The server keeps two kinds (core standard 27):
///
/// - **A moment**, when something happened or runs out: an order's
///   `created_at`, `closed_at`, a code's `expires_at`. It is kept on the
///   server's one clock, UTC, and mostly comes without saying so
///   (`2026-12-22 08:00:00`). `DateTime.parse` takes that for the phone's own
///   time, two hours early in South Africa. Read it with [moment], compare
///   and sort what that gives, and write it on a screen with [wall].
/// - **A time somebody typed or picked**: a delivery slot, a booking, a
///   deadline, a birthday. It is already the time on the business's wall.
///   Read it with plain `DateTime.parse`; never with this.
abstract class StoredTime {
  StoredTime._();

  /// The setting the server sends the business's clock in, see
  /// [readOffsets]. A server that doesn't send it yet leaves [wall] on the
  /// phone's own clock.
  static const String offsetsKey = 'utc_offsets';

  static final RegExp _day = RegExp(r'^[+-]?\d{4,6}-?\d\d-?\d\d$');

  /// The moment [value] (the server's text) stands for, on the phone's clock,
  /// to compare with `DateTime.now()`; null when it is no time. A time that
  /// names its zone (`Z`, `+02:00`) is taken at its word, one that doesn't is
  /// the server's: UTC. A day without a time stays that day.
  static DateTime? moment(Object? value) {
    if (value is DateTime) return value.toLocal();
    final String text = '${value ?? ''}'.trim();
    final DateTime? at = DateTime.tryParse(text);
    if (at == null || at.isUtc || _day.hasMatch(text)) return at?.toLocal();
    return DateTime.utc(at.year, at.month, at.day, at.hour, at.minute,
            at.second, at.millisecond, at.microsecond)
        .toLocal();
  }

  /// [moment] as the clock on the business's own wall shows it, to write on a
  /// screen. Never compare it with `DateTime.now()`: use [wallNow] to ask
  /// whether it is today there.
  static DateTime wall(DateTime moment) {
    final int? minutes = _minutesAt(moment);
    if (minutes == null) return _asWall(moment.toLocal());
    return moment.toUtc().add(Duration(minutes: minutes));
  }

  /// The server's text for a moment, as the business's wall clock shows it. A
  /// day without a time stays that day, wherever the phone is.
  static DateTime? wallOf(Object? value) {
    final DateTime? at = moment(value);
    if (at == null) return null;
    return _day.hasMatch('$value'.trim()) ? _asWall(at) : wall(at);
  }

  /// Now, on the business's wall.
  static DateTime wallNow() => wall(DateTime.now());

  /// Whether two times on the wall fall on the same day.
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Kept as UTC, so an hour the phone's own summer time skips is not moved.
  static DateTime _asWall(DateTime t) => DateTime.utc(t.year, t.month, t.day,
      t.hour, t.minute, t.second, t.millisecond, t.microsecond);

  static String? _read;
  static List<(int, int)> _offsets = const [];

  static int? _minutesAt(DateTime moment) {
    String text = '';
    for (final setting in LocalStorage.getSettingsList()) {
      if (setting.key == offsetsKey) text = setting.value ?? '';
    }
    if (text != _read) {
      _offsets = readOffsets(text);
      _read = text;
    }
    if (_offsets.isEmpty) return null;
    final int at = moment.millisecondsSinceEpoch ~/ 1000;
    int minutes = _offsets.first.$2;
    for (final (int from, int offset) in _offsets) {
      if (from > at) break;
      minutes = offset;
    }
    return minutes;
  }

  /// The server's `from:minutes,from:minutes`: from each moment (seconds since
  /// 1970, UTC) on, how far the business's clock is ahead of UTC. More than
  /// one where the country has summer time. Empty when any of it can't be read.
  static List<(int, int)> readOffsets(String text) {
    final List<(int, int)> out = [];
    for (final String part in text.split(',')) {
      final List<String> pair = part.trim().split(':');
      final int? from = int.tryParse(pair.first);
      final int? minutes = pair.length == 2 ? int.tryParse(pair.last) : null;
      if (from == null || minutes == null) return const [];
      out.add((from, minutes));
    }
    return out..sort((a, b) => a.$1.compareTo(b.$1));
  }
}
