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

// Which Pulsar SDKs the signed-in business may use on the one site, for every app and SDK (Ray 2026-12-19: "So in
// one site you will also hide buttons"; Ray 2026-12-20: shared features go in the SDK they belong to). Pulsar's
// api.system.my_sdks answers {"sdks": [...]} with the business's SDK folder names from its plan, or "*" where nothing
// is gated. The server refuses the rest anyway (core standard 3); this only keeps their buttons off the screen.
// The same answer says whether the account is somebody's own and no business: they chose Personal when they signed up.

import 'package:flutter/foundation.dart';

import 'package:base_sdk/src/handlers/platform_gateway.dart';

/// Sends one platform cmd and returns its answer (a fake in tests).
typedef SdkAccessCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

class SdkAccess {
  SdkAccess([SdkAccessCall? call]) : _call = call ?? const PlatformGateway().tenant;
  final SdkAccessCall _call;

  /// The one list every app reads. Tests and renders swap this for a fake.
  static SdkAccess instance = SdkAccess();

  /// The business's SDK folder names; null for every SDK (not read yet, nothing gated, an older server, or no
  /// answer). Showing a button by mistake costs a refused call; hiding one by mistake would lose a screen, so unsure
  /// means shown.
  final ValueNotifier<Set<String>?> allowed = ValueNotifier<Set<String>?>(null);

  /// Whether this is a person's own account and no business, so an app leaves out what is only for a business (Ray,
  /// 2026-12-04: "Business and personal"). False until the server says so, and on an older server.
  final ValueNotifier<bool> personal = ValueNotifier<bool>(false);

  /// Whether the business has the SDK whose folder name is [sdk] (for example 'projects' or 'tender').
  bool allows(String sdk) {
    final a = allowed.value;
    return a == null || a.contains(sdk);
  }

  Future<void>? _reading;
  bool _asked = false;

  /// Reads the list again; calls that come while one is reading share it.
  Future<void> refresh() {
    _asked = true;
    return _reading ??= _read().whenComplete(() => _reading = null);
  }

  /// Reads the list once, for screens that draw often (a refresh elsewhere keeps it current).
  Future<void> ensure() => _asked ? Future<void>.value() : refresh();

  Future<void> _read() async {
    try {
      dynamic m = await _call('api.system.my_sdks', const {});
      if (m is Map && m['message'] is Map) m = m['message'];
      final v = m is Map ? m['sdks'] : null;
      personal.value = m is Map && m['personal'] == true;
      allowed.value = v is List ? {for (final s in v) if (s is String && s.isNotEmpty) s} : null;
    } catch (_) {
      // Keep what we had: the server still refuses what the plan leaves out.
    }
  }
}
