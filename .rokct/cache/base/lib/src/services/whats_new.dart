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

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'app_error_reporter.dart';
import 'demo_session.dart';
import 'local_storage.dart';

/// One release's note, as the release workflow packs it into the app.
class WhatsNewNote {
  final String version;
  final String notes;

  /// Set for a note the server serves (a feature that went live without an
  /// app update): the sheet then says "What's new" with this title, not a
  /// version.
  final String? serverTitle;
  const WhatsNewNote(this.version, this.notes, {this.serverTitle});
}

/// The in-app "What's new" note (Ray, 2026-11-27).
///
/// The release workflow (shared-workflows universal-release.yml, step
/// "Pack What's New Into The App") writes the note BEFORE it builds, into
/// [asset], so every version carries its own note, never the previous
/// release's. [due] answers once per version: a fresh install only records
/// the version (nothing to compare with), an update shows the note once.
/// Nothing is fetched, so GitHub limits never apply.
class WhatsNew {
  WhatsNew._();

  static const asset = 'assets/whats_new.json';
  static const storageKey = 'whats_new.v1';

  /// Reads the packed note; null when the build packed none.
  static Future<WhatsNewNote?> load({AssetBundle? bundle}) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(asset);
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final v = '${j['version'] ?? ''}'.trim();
      final n = '${j['notes'] ?? ''}'.trim();
      if (v.isEmpty || n.isEmpty) return null;
      return WhatsNewNote(v, n);
    } catch (_) {
      return null;
    }
  }

  /// The note to show now, or null. Marks the version as seen either way.
  ///
  /// Keyed by the installed build, not the version: a rebuild of the same
  /// version (bug fixes, an SDK pin) gets a new build number, and its
  /// rewritten note replaces the old one, so it shows once more. [build]
  /// is for tests; the app reads its own.
  static Future<WhatsNewNote?> due({AssetBundle? bundle, String? build}) async {
    if (DemoSession.demoActive) return null;
    final note = await load(bundle: bundle);
    if (note == null) return null;
    final b = build ?? (await PackageInfo.fromPlatform()).buildNumber;
    final key = '${note.version}+$b';
    final seen = LocalStorage.getJson(storageKey)?['seen'];
    if (seen == key) return null;
    await LocalStorage.setJson(storageKey, {'seen': key});
    return seen == null ? null : note;
  }

  static const serverKey = 'whats_new.server.v1';

  /// The server's note (GET /api/method/api.whats_new.server on the hub),
  /// shown once per note id (Ray 2026-12-11: many features go live on the
  /// server with no app update). The first id a device sees is only
  /// recorded, like a fresh install. [fetch] is for tests. Never throws.
  static Future<WhatsNewNote?> serverDue({String? hub, String? app, Future<String?> Function(Uri)? fetch}) async {
    if (DemoSession.demoActive) return null;
    try {
      final base = (hub ?? AppErrorReporter.hubUrl).replaceAll(RegExp(r'/+$'), '');
      if (base.isEmpty) return null;
      final a = app ?? AppErrorReporter.app;
      final url = Uri.parse('$base/api/method/api.whats_new.server${a.isEmpty ? '' : '?app=${Uri.encodeQueryComponent(a)}'}');
      final raw = await (fetch ?? _get)(url);
      if (raw == null) return null;
      final j = jsonDecode(raw);
      final msg = j is Map ? j['message'] : null;
      final n = msg is Map ? msg['note'] : null;
      if (n is! Map) return null;
      final id = '${n['id'] ?? ''}'.trim();
      final notes = '${n['notes'] ?? ''}'.trim();
      if (id.isEmpty || notes.isEmpty) return null;
      final seen = LocalStorage.getJson(serverKey)?['seen'];
      if (seen == id) return null;
      await LocalStorage.setJson(serverKey, {'seen': id});
      if (seen == null) return null;
      final title = '${n['title'] ?? ''}'.trim();
      return WhatsNewNote(id, notes, serverTitle: title);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _get(Uri url) async {
    final r = await http.get(url).timeout(const Duration(seconds: 10));
    return r.statusCode == 200 ? r.body : null;
  }
}
