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
import 'package:base_sdk/src/services/demo_session.dart';

/// The person's email connection, shared by every module and by Sticks
/// (Ray 2026-12-07: "connected in both sides"; one curated list). It lives in
/// core Pulsar (`api.connectors.email.*`); the password stays there and is
/// never returned.
class EmailConnection {
  final bool connected;
  final String email;

  /// A user-safe line from the server when something went wrong.
  final String? message;

  /// True when the servers could not be found from the address, so the
  /// connect form asks for them.
  final bool needsServers;

  const EmailConnection({
    this.connected = false,
    this.email = '',
    this.message,
    this.needsServers = false,
  });

  factory EmailConnection.fromReply(dynamic reply) {
    final r = reply is Map && reply['message'] is Map ? reply['message'] as Map : reply;
    if (r is! Map) return const EmailConnection();
    final status = (r['status'] ?? '').toString();
    return EmailConnection(
      connected: status == 'connected',
      email: (r['email'] ?? '').toString(),
      message: status == 'error' || status == 'needs_servers' ? (r['message'] ?? '').toString() : null,
      needsServers: status == 'needs_servers',
    );
  }
}

class EmailConnector {
  final PlatformGateway gateway;
  const EmailConnector({this.gateway = const PlatformGateway()});

  static const String statusCmd = 'api.connectors.email.status';
  static const String connectCmd = 'api.connectors.email.connect';
  static const String disconnectCmd = 'api.connectors.email.disconnect';

  Future<EmailConnection> status() async {
    if (DemoSession.demoActive) return const EmailConnection(connected: true, email: 'accounts@sample-company.co.za');
    return EmailConnection.fromReply(await gateway.tenant(statusCmd));
  }

  Future<EmailConnection> connect({
    required String email,
    required String password,
    String? imapHost,
    String? smtpHost,
  }) async {
    if (DemoSession.demoActive) return EmailConnection(connected: true, email: email.trim());
    return EmailConnection.fromReply(await gateway.tenant(connectCmd, {
      'email_address': email.trim(),
      'password': password,
      if (imapHost != null && imapHost.trim().isNotEmpty) 'imap_host': imapHost.trim(),
      if (smtpHost != null && smtpHost.trim().isNotEmpty) 'smtp_host': smtpHost.trim(),
    }));
  }

  Future<EmailConnection> disconnect() async {
    if (DemoSession.demoActive) return const EmailConnection();
    return EmailConnection.fromReply(await gateway.tenant(disconnectCmd));
  }
}
