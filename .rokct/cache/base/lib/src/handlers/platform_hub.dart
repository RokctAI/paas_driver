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

// Where the hub's own cmds (control:*) answer, for every app and SDK (queue
// item 156; moved from the Sticks app's WorkspaceLink, agent #1577). An app's
// base URL can be a server with no gateway of its own (the Sticks engine at
// https://platform.usesticks.com/sticks-engine), so hub calls go to the base
// URL's origin. Once the one site runs in business mode the hub's cmds belong
// to Sticks Platforms (https://sp.usesticks.com), which the platform address
// names through core api.platform.hub (queue item 120).

import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';

class PlatformHub {
  PlatformHub._();

  /// The server at [baseUrl]'s origin.
  static String origin(String baseUrl) => Uri.parse(baseUrl).origin;

  /// A guest call to the hub's own cmds, at [address].
  static Future<dynamic> call(String cmd, Map<String, dynamic> payload) async => const PlatformGateway()
      .call(cmd, payload: payload, requireAuth: false, baseUrl: await address(AppConstants.baseUrl));

  /// Asks a server a guest cmd; tests set a fake here.
  static Future<dynamic> Function(String origin, String cmd) ask = (origin, cmd) =>
      const PlatformGateway().call(cmd, payload: const {}, requireAuth: false, baseUrl: origin);

  static final Map<String, String> _found = {};

  /// Where the hub's own cmds answer for an app at [baseUrl]. The platform
  /// address is asked once (api.platform.hub). Before the one-site switch
  /// that cmd is not found and the hub stays at [origin]. Only an https
  /// address under the same parent domain is taken, and only a found one is
  /// kept, so a running app picks up the switch on its next call.
  static Future<String> address(String baseUrl) async {
    final at = origin(baseUrl);
    final known = _found[at];
    if (known != null) return known;
    try {
      final out = _unwrap(await ask(at, 'api.platform.hub'));
      final site = out is Map ? sameParent(at, '${out['site'] ?? ''}') : null;
      if (site != null) return _found[at] = site;
    } catch (_) {}
    return at;
  }

  /// [site]'s origin when it is https and shares [origin]'s parent domain
  /// (platform.usesticks.com and sp.usesticks.com), else null.
  static String? sameParent(String origin, String site) {
    final a = Uri.tryParse(origin), b = Uri.tryParse(site.trim());
    if (a == null || b == null || b.scheme != 'https' || b.host.isEmpty || !b.host.contains('.')) return null;
    final parent = a.host.contains('.') ? a.host.substring(a.host.indexOf('.') + 1) : a.host;
    if (!parent.contains('.') || !b.host.endsWith('.$parent')) return null;
    return b.origin;
  }

  /// Tests forget the found addresses here.
  static void forget() => _found.clear();

  static Object? _unwrap(Object? v) => v is Map && v.containsKey('message') ? v['message'] : v;
}
