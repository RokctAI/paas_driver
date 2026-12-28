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

import 'package:base_sdk/src/handlers/platform_gateway.dart';

import 'automations_data.dart';

/// One call to the tenant backend: the cmd and its payload.
/// [PlatformGateway.tenant] by default; tests and renders pass a fake.
typedef AutomationsCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

/// Reads and switches the ready-made automations (Pulsar `api.automations.*`).
/// Every call throws when the server refuses; the page shows its reason.
class AutomationsRepository {
  final AutomationsCall _call;
  AutomationsRepository([AutomationsCall? call]) : _call = call ?? const PlatformGateway().tenant;

  Future<AutomationsBoard> board() async => AutomationsBoard.fromReply(await _call('api.automations.list', const {}));

  /// On. With [subject] and [message] this is the owner's yes to exactly
  /// those words; without them Pulsar uses the ones they said yes to before.
  Future<AutomationsBoard> switchOn(String key, {String? subject, String? message, int? days}) async =>
      AutomationsBoard.fromReply(await _call('api.automations.switch_on', {
        'key': key,
        if (subject != null) 'subject': subject,
        if (message != null) 'message': message,
        if (days != null) 'days': days,
      }));

  Future<AutomationsBoard> switchOff(String key) async =>
      AutomationsBoard.fromReply(await _call('api.automations.switch_off', {'key': key}));

  Future<List<AutomationMessage>> sent({int limit = 30}) async =>
      AutomationMessage.listFromReply(await _call('api.automations.sent', {'limit': limit}));

  Future<void> stopFor(String email, bool on) => _call('api.automations.stop_for', {'email': email, 'on': on ? 1 : 0});

  Future<AutomationsBoard> answersTo(String email) async =>
      AutomationsBoard.fromReply(await _call('api.automations.answers_to', {'email': email}));
}
