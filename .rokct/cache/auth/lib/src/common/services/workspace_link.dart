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

// compliance-ignore-file: obs-flutter-trace (no HTTP here: hub calls go through base_sdk PlatformGateway, whose shared Dio stack owns tracing)

// Finding which business address a person signs in at, from their work
// email, for every app on the one site (queue item 156; moved from the Sticks
// app's "Link your workspace", Ray 2026-12-03 / 2026-12-04). The hub checks
// the email's company has a serving plan and emails a 6-digit code
// (control:link_workspace); the code, or the emailed link's token, gives back
// the site's address once (control:link_workspace_redeem). The hub answers
// the same for an email it does not know, so "sent" never says whether a
// company was found. Each app draws its own screens around these steps.

import 'package:base_sdk/base_sdk.dart' show PlatformHub;
import 'package:dio/dio.dart' show DioException;

/// Why a code was not taken.
enum WorkspaceLinkError { wrongCode, expired, failed }

class WorkspaceLinkException implements Exception {
  final WorkspaceLinkError reason;
  const WorkspaceLinkException(this.reason);
  @override
  String toString() => 'WorkspaceLinkException($reason)';
}

class WorkspaceLink {
  final Future<dynamic> Function(String cmd, Map<String, dynamic> payload) _hub;

  /// [hub] sends one hub cmd (tests pass a fake); by default the guest call
  /// at base_sdk's [PlatformHub.address].
  WorkspaceLink({Future<dynamic> Function(String cmd, Map<String, dynamic> payload)? hub})
      : _hub = hub ?? PlatformHub.call;

  /// The path of the emailed link (`<scheme>://link-workspace?t=&e=`), as
  /// base_sdk's IncomingLinks names it.
  static const String linkPath = 'link-workspace';

  /// The email and token an emailed link carries, or null when either is
  /// missing.
  static ({String email, String token})? fromLink(Uri uri) {
    final token = uri.queryParameters['t'] ?? '';
    final email = uri.queryParameters['e'] ?? '';
    return token.isEmpty || email.isEmpty ? null : (email: email, token: token);
  }

  /// Whether [email] looks like an address worth asking the hub about.
  static bool looksLikeEmail(String email) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

  static Object? _unwrap(Object? v) => v is Map && v.containsKey('message') ? v['message'] : v;

  /// Asks the hub to email a code to [email]. When the email's site is the
  /// hub itself, the hub answers with it at once and no code is sent (Ray,
  /// 2026-12-09): that site comes back here, else null.
  Future<Uri?> send(String email) async {
    Object? out;
    try {
      out = _unwrap(await _hub('control:link_workspace', {'email': email.trim()}));
    } catch (_) {
      throw const WorkspaceLinkException(WorkspaceLinkError.failed);
    }
    if (out is! Map || out['status'] != 'linked') return null;
    final site = Uri.tryParse('${out['site'] ?? ''}');
    return site != null && site.scheme == 'https' && site.host.isNotEmpty ? site : null;
  }

  /// Trades the code (or the emailed link's token) for the company's https
  /// site address.
  Future<Uri> redeem(String email, {String? code, String? token}) async {
    Object? out;
    try {
      out = _unwrap(await _hub('control:link_workspace_redeem', {
        'email': email.trim(),
        if (code != null) 'code': code.trim(),
        if (token != null) 'token': token,
      }));
    } on DioException catch (e) {
      final said = '${e.response?.data}';
      throw WorkspaceLinkException(said.contains('not right')
          ? WorkspaceLinkError.wrongCode
          : said.contains('run out')
              ? WorkspaceLinkError.expired
              : WorkspaceLinkError.failed);
    } catch (_) {
      throw const WorkspaceLinkException(WorkspaceLinkError.failed);
    }
    final site = out is Map ? Uri.tryParse('${out['site'] ?? ''}') : null;
    if (site == null || site.scheme != 'https' || site.host.isEmpty) {
      throw const WorkspaceLinkException(WorkspaceLinkError.failed);
    }
    return site;
  }
}
