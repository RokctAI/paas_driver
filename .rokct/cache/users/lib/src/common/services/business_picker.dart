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

// compliance-ignore-file: obs-flutter-trace (no HTTP here: the cmd goes through the caller's gateway, base_sdk PlatformGateway by default, whose shared Dio stack owns tracing)

// Picking a business when a person manages more than one, for every app on
// the one site (queue item 157; moved from the Sticks app's business switcher
// and its Tenders and Projects pickers). Pulsar's api.platform.spaces lists
// the businesses the signed-in account may work in: at a business's address
// that business alone (current), at the platform address every business a
// platform administrator links, none current (Ray 2026-12-19: "Super admin
// lives outside businesses including his sticks platforms he just link
// them"). Each app draws its own picker around this list.

import 'package:base_sdk/base_sdk.dart' show PlatformGateway;
import 'package:flutter/foundation.dart' show ValueNotifier;

/// Sends one Pulsar cmd and answers its reply.
typedef BusinessCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

/// A business the person may work in ({space, name, current} from
/// api.platform.spaces). [current] is the business whose address they
/// signed in at.
class BusinessChoice {
  final String space, name;
  final bool current;
  const BusinessChoice(this.space, this.name, {this.current = false});
}

class BusinessPicker {
  final BusinessCall _call;

  /// [call] sends the cmd (an app with its own Pulsar session passes its
  /// own, tests a fake); by default the tenant call of base_sdk's
  /// [PlatformGateway].
  BusinessPicker({BusinessCall? call}) : _call = call ?? const PlatformGateway().tenant;

  /// The cmd that lists the businesses.
  static const String cmd = 'api.platform.spaces';

  /// The businesses in a reply (bare or under `message`); a row with no
  /// space is skipped, and one with no name shows its space.
  static List<BusinessChoice> fromReply(dynamic r) {
    final m = r is Map ? (r['message'] is Map ? r['message'] as Map : r) : const {};
    final rows = m['spaces'] is List ? m['spaces'] as List : const [];
    return [
      for (final x in rows)
        if (x is Map && '${x['space'] ?? ''}'.trim().isNotEmpty)
          BusinessChoice(
            '${x['space']}'.trim(),
            '${x['name'] ?? ''}'.trim().isEmpty ? '${x['space']}'.trim() : '${x['name']}'.trim(),
            current: x['current'] == true,
          ),
    ];
  }

  /// The businesses the person may pick. Empty when Pulsar has no list
  /// (a site before one-site Pulsar) or could not answer, so a single
  /// business sees no picker.
  Future<List<BusinessChoice>> list() async {
    try {
      return fromReply(await _call(cmd, const {}));
    } catch (_) {
      return const [];
    }
  }

  // ---- the business a platform administrator works in ----------------

  /// The businesses a platform administrator links, the first one
  /// (Sticks Platforms) first. Empty for everyone else: their business is
  /// the address they signed in at, and the app shows no switcher.
  final ValueNotifier<List<BusinessChoice>> businesses = ValueNotifier(const []);

  /// The business a platform administrator works in; null for a
  /// business's own person. Setting it directly does not call [onSpace].
  String? space;

  /// Called when [space] changes through [load], [pick] or [clear], so the
  /// app can keep it for next time.
  void Function(String? space)? onSpace;

  void _set(String? next) {
    if (next == space) return;
    space = next;
    onSpace?.call(next);
  }

  /// Reads the list. At a business's address its one business is current:
  /// nothing to pick. At the platform address none is current: the
  /// administrator works in [space] kept from last time when it is still
  /// listed, else the first.
  ///
  /// A list that can't be read now says nothing about the businesses: what
  /// was there stays, and the caller may ask again. Why fixed (Claude Duet,
  /// 2026-12-26, agent queue item 946): an app opened without a connection
  /// forgot the business and the switcher, and had them back only after a
  /// new sign-in.
  Future<void> load() async {
    final List<BusinessChoice> rows;
    try {
      final reply = await _call(cmd, const {});
      if (reply == null) return; // not signed in yet: no answer either
      rows = fromReply(reply);
    } catch (_) {
      return;
    }
    if (rows.isEmpty || rows.any((b) => b.current)) {
      clear();
      return;
    }
    businesses.value = List.unmodifiable(rows);
    final kept = space;
    _set(rows.any((b) => b.space == kept) ? kept : rows.first.space);
  }

  /// Moves to another listed business. [renew] makes the app's session for
  /// it (a new sign-in of that business); when it fails the business from
  /// before stays, and the error is rethrown. Picking the one already in
  /// use, or one not listed, does nothing and answers false.
  Future<bool> pick(String next, Future<void> Function() renew) async {
    if (next == space || !businesses.value.any((b) => b.space == next)) return false;
    final was = space;
    _set(next);
    try {
      await renew();
    } catch (_) {
      _set(was);
      rethrow;
    }
    return true;
  }

  /// Forgets the list and the business (signing out, or a sign-in that
  /// names no business).
  void clear() {
    businesses.value = const [];
    _set(null);
  }
}
