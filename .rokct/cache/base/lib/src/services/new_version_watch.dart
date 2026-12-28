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

// "We have notification like this metrolist too?" (Ray, 2026-12-20, with
// Metrolist's "14.2.0 is ready. Tap to download and install the update").
// NewVersionSheet only checks when the app is opened, so a closed app never
// told anyone. This keeps the phone checking by itself: on Android, for a
// copy installed from GitHub, the app shell's UpdateWatchBridge runs a
// WorkManager job about twice a day that asks GitHub for the latest release
// and posts "<app> <version> is ready" once per version. A tap opens the app
// and [takeOpened] tells NewVersionSheet to start the download at once.
// Store installs (Play and the rest) are left to the store: the job is
// stopped. Windows and other platforms keep the check on start only.
// Everything fails quiet: an older shell without the bridge changes nothing.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;

import 'app_helpers.dart';
import 'new_version.dart';
import 'tr_keys.dart';

abstract class NewVersionWatch {
  static const _channel = MethodChannel('rokct.base_sdk/update_watch');

  /// Test seam for the platform channel.
  @visibleForTesting
  static Future<Object?> Function(String method, [Map<String, Object?>? args])? invoke;

  @visibleForTesting
  static void reset() => invoke = null;

  static Future<Object?> _call(String method, [Map<String, Object?>? args]) =>
      (invoke ?? _channel.invokeMethod<Object?>)(method, args);

  static bool get _android => NewVersionCheck.currentPlatform() == 'android';

  /// Starts (or keeps) the background check for a GitHub install, with the
  /// notification's words in the person's language; stops it for a store
  /// install or when no releases repo is set. Run once per start.
  static Future<void> sync({String repo = NewVersionCheck.releasesRepo}) async {
    if (!_android) return;
    try {
      final fromRepo = RegExp(r'^[\w.-]+/[\w.-]+$').hasMatch(repo) && await NewVersionCheck.source() == InstallSource.repo;
      if (!fromRepo) {
        await _call('unwatch');
        return;
      }
      final t = AppHelpers.getTranslation;
      await _call('watch', {
        'repo': repo,
        'title': t(TrKeys.updateNoticeTitle),
        'body': t(TrKeys.updateNoticeBody),
        'channel': t(TrKeys.appUpdates),
      });
    } catch (e) {
      debugPrint('==> NewVersionWatch: could not set the check: $e');
    }
  }

  /// True once after the person tapped the update notification.
  static Future<bool> takeOpened() async {
    if (!_android) return false;
    try {
      return await _call('takeOpened') == true;
    } catch (_) {
      return false;
    }
  }

  /// Removes the notification once the app shows the update itself.
  static Future<void> clear() async {
    if (!_android) return;
    try {
      await _call('clear');
    } catch (_) {}
  }
}
