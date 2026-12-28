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

// "New version available" (Ray, 2026-12-05: "For dart I wanted app to check
// if new version is available", like Metrolist does). Unlike MinimumBuild,
// this never blocks: it only tells the app that a newer release exists.
//
// It first asks where the app came from. A store install (Play, Huawei,
// Amazon, Samsung, Microsoft Store) is left to the store, which updates it
// itself, so nothing is offered. An install from the repo (an APK or the
// Windows setup from GitHub Releases) asks GitHub for the latest release of
// the repo given by `--dart-define=RELEASES_REPO=Owner/name` and, when its tag
// is newer than the running version, returns it with the download for this
// platform. No repo set, no network, a draft or prerelease, or anything it
// cannot read: nothing is offered (fails quiet).

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

/// Where this copy of the app was installed from.
enum InstallSource { store, repo, unknown }

/// A newer release than the one running.
@immutable
class NewVersion {
  /// The release's version, without a leading `v` (e.g. `1.2.14`).
  final String version;

  /// The version that is running.
  final String current;

  /// The file to download for this platform, or the release page when the
  /// release has none for it.
  final String url;

  /// The release notes, as written on the release (may be empty).
  final String notes;

  /// The file's size in bytes, when the release says it.
  final int? size;

  const NewVersion({required this.version, required this.current, required this.url, this.notes = '', this.size});
}

abstract class NewVersionCheck {
  NewVersionCheck._();

  /// `Owner/name` of the repo whose releases this app ships from.
  static const String releasesRepo = String.fromEnvironment('RELEASES_REPO');

  /// Android installers that are app stores (they update the app themselves).
  static const Set<String> storeInstallers = {
    'com.android.vending', // Google Play
    'com.huawei.appmarket', // Huawei AppGallery
    'com.amazon.venezia', // Amazon Appstore
    'com.sec.android.app.samsungapps', // Galaxy Store
  };

  /// Test seams.
  @visibleForTesting
  static Future<({String version, String? installer})> Function()? identity;
  @visibleForTesting
  static String Function()? platform;
  @visibleForTesting
  static String? Function()? executablePath;
  @visibleForTesting
  static http.Client? client;

  @visibleForTesting
  static void reset() {
    identity = null;
    platform = null;
    executablePath = null;
    client = null;
  }

  /// Where this copy came from. Android reads which app installed it; Windows
  /// counts an app under `WindowsApps` (packaged, from the Microsoft Store)
  /// as a store install.
  static Future<InstallSource> source() async {
    try {
      final p = (platform ?? _platform)();
      if (p == 'android') {
        final me = await (identity ?? _identity)();
        return sourceFor(platform: p, installer: me.installer);
      }
      return sourceFor(platform: p, executable: (executablePath ?? _exe)());
    } catch (_) {
      return InstallSource.unknown;
    }
  }

  /// The rule for [source], without platform calls.
  @visibleForTesting
  static InstallSource sourceFor({required String platform, String? installer, String? executable}) {
    switch (platform) {
      case 'android':
        return installer != null && storeInstallers.contains(installer) ? InstallSource.store : InstallSource.repo;
      case 'windows':
        if (executable == null) return InstallSource.unknown;
        return executable.toLowerCase().contains(r'\windowsapps\') ? InstallSource.store : InstallSource.repo;
      default:
        // iOS, macOS and web only come from a store or the web: nothing to offer.
        return InstallSource.store;
    }
  }

  /// A newer release, when this copy came from the repo and one exists.
  /// Null otherwise; never throws.
  static Future<NewVersion?> check({String repo = releasesRepo}) async {
    if (!RegExp(r'^[\w.-]+/[\w.-]+$').hasMatch(repo)) return null;
    try {
      if (await source() != InstallSource.repo) return null;
      final me = await (identity ?? _identity)();
      final res = await (client ?? http.Client())
          .get(Uri.parse('https://api.github.com/repos/$repo/releases/latest'), headers: const {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      return decide(jsonDecode(res.body), current: me.version, platform: (platform ?? _platform)());
    } catch (e) {
      debugPrint('==> NewVersionCheck: could not check: $e');
      return null;
    }
  }

  /// The rule itself: [release] is GitHub's latest-release answer.
  @visibleForTesting
  static NewVersion? decide(Object? release, {required String current, required String platform}) {
    if (release is! Map) return null;
    if (release['draft'] == true || release['prerelease'] == true) return null;
    final tag = _clean('${release['tag_name'] ?? ''}');
    if (compare(tag, current) <= 0) return null;
    final page = '${release['html_url'] ?? ''}';
    final assets = release['assets'] is List ? release['assets'] as List : const [];
    String? file;
    int? size;
    for (final a in assets) {
      if (a is! Map) continue;
      final name = '${a['name'] ?? ''}';
      final lower = name.toLowerCase();
      final url = '${a['browser_download_url'] ?? ''}';
      if (!url.startsWith('https://')) continue;
      final fits = switch (platform) {
        // Exactly `.apk`: a copy named `.APK` is there for Sticks up to
        // 1.2.47, whose own installer step fails. Those versions open it in
        // the browser instead.
        'android' => name.endsWith('.apk') && !lower.contains('debug'),
        'windows' => lower.endsWith('.exe') && lower.contains('setup'),
        _ => false,
      };
      if (fits) {
        file = url;
        size = (a['size'] as num?)?.toInt();
        break;
      }
    }
    final url = file ?? (page.startsWith('https://') ? page : null);
    if (url == null) return null;
    return NewVersion(version: tag, current: _clean(current), url: url, notes: readableNotes('${release['body'] ?? ''}'), size: size);
  }

  /// The release body as the person reads it (Ray, 2026-12-09: the notes
  /// showed raw formatting): drops the generator's machinery (the
  /// "Release vX" heading the sheet title already says, the Authors line,
  /// `---` rules, the collapsed <details> block and any other HTML tag) and
  /// unwraps single-star italics, which the sheet does not draw.
  @visibleForTesting
  static String readableNotes(String body) {
    var t = body.replaceAll('\r\n', '\n');
    t = t.replaceAll(RegExp(r'<details>[\s\S]*?</details>', caseSensitive: false), '');
    t = t.replaceAll(RegExp(r'<[^>]+>'), '');
    // Commit links the generator writes after each item, "([6c57cd2](url))",
    // show as raw text: drop them (Ray 2026-12-11: a commit link is a real
    // link or not there at all). Any other markdown link keeps only its text.
    t = t.replaceAll(RegExp(r'\s*\(\[[0-9a-f]{7,40}\]\([^)]*\)\)'), '');
    t = t.replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m[1]!);
    final out = <String>[];
    for (final raw in t.split('\n')) {
      final line = raw.trim();
      if (RegExp(r'^#{1,6}\s+.*release\s+v?\d', caseSensitive: false).hasMatch(line)) continue;
      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(line)) continue;
      if (RegExp(r'^\*\*authors?:\*\*', caseSensitive: false).hasMatch(line)) continue;
      // *text* (not **bold**) becomes text.
      out.add(raw.replaceAllMapped(RegExp(r'(?<!\*)\*(?!\*)([^*\n]+?)(?<!\*)\*(?!\*)'), (m) => m[1]!));
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Compares dotted versions (`1.2.13` vs `1.2.9`); a build suffix after
  /// `+` or `-` is ignored. Unreadable parts count as 0.
  @visibleForTesting
  static int compare(String a, String b) {
    List<int> parts(String v) => _clean(v).split(RegExp(r'[+-]')).first.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < (x.length > y.length ? x.length : y.length); i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d.sign;
    }
    return 0;
  }

  /// The platform this copy runs on (`android`, `windows`, ...), through the
  /// [platform] test seam.
  static String currentPlatform() => (platform ?? _platform)();

  static String _clean(String v) => v.trim().replaceFirst(RegExp(r'^[vV]'), '');

  static Future<({String version, String? installer})> _identity() async {
    final info = await PackageInfo.fromPlatform();
    return (version: info.version, installer: info.installerStore);
  }

  static String? _exe() => kIsWeb ? null : Platform.resolvedExecutable;

  static String _platform() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    return 'linux';
  }
}
