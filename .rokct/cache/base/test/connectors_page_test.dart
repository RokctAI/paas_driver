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

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:base_sdk/src/application/connectors/email_connector.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';
import 'package:base_sdk/src/presentation/pages/connectors/connectors_page.dart';
import 'package:base_sdk/src/presentation/pages/connectors/connectors_section.dart';
import 'package:base_sdk/src/presentation/pages/profile/profile_section_registry.dart';

class _Gateway extends PlatformGateway {
  _Gateway(this.replies);
  final Map<String, dynamic> replies;
  final calls = <(String, Map<String, dynamic>?)>[];
  @override
  Future<dynamic> tenant(String cmd, [Map<String, dynamic>? payload]) async {
    calls.add((cmd, payload));
    return replies[cmd];
  }
}

Widget _app(Widget child) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, __) => MaterialApp(home: child),
    );

void main() {
  test('one shared name: api.connectors.email', () {
    expect(EmailConnector.statusCmd, 'api.connectors.email.status');
    expect(EmailConnector.connectCmd, 'api.connectors.email.connect');
    expect(EmailConnector.disconnectCmd, 'api.connectors.email.disconnect');
  });

  test('reads the gateway envelope and the plain reply', () {
    expect(EmailConnection.fromReply({'message': {'status': 'connected', 'email': 'a@b.co'}}).email, 'a@b.co');
    expect(EmailConnection.fromReply({'status': 'needs_servers', 'message': 'Add servers'}).needsServers, isTrue);
    expect(EmailConnection.fromReply({'status': 'not_connected'}).connected, isFalse);
  });

  test('opt-in: no Connectors card unless a business SDK registers it', () {
    ProfileSectionRegistry.I.reset();
    ProfileSectionRegistry.I.ensureDefaultSections();
    expect(ProfileSectionRegistry.I.contains(ConnectorsSection.sectionId), isFalse);
    ConnectorsSection.register();
    ConnectorsSection.register();
    final ids = ProfileSectionRegistry.I.sections.map((s) => s.id).toList();
    expect(ids.where((i) => i == ConnectorsSection.sectionId).length, 1);
    expect(ids, containsAllInOrder([ConnectorsSection.sectionId, 'base.footer']));
    ProfileSectionRegistry.I.reset();
  });

  testWidgets('shows a connected mailbox and disconnects it', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = _Gateway({
      EmailConnector.statusCmd: {'message': {'status': 'connected', 'email': 'accounts@sample.co.za'}},
      EmailConnector.disconnectCmd: {'message': {'status': 'not_connected'}},
    });
    await t.pumpWidget(_app(ConnectorsPage(connector: EmailConnector(gateway: g))));
    await t.pumpAndSettle();
    expect(find.text('accounts@sample.co.za'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('base.connectors.email')));
    await t.pumpAndSettle();
    expect(g.calls.map((c) => c.$1), contains(EmailConnector.disconnectCmd));
  });

  testWidgets('connect asks for servers only when they were not found', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = _Gateway({
      EmailConnector.statusCmd: {'message': {'status': 'not_connected'}},
      EmailConnector.connectCmd: {'message': {'status': 'needs_servers', 'message': 'Add servers'}},
    });
    await t.pumpWidget(_app(Scaffold(body: EmailConnectSheet(connector: EmailConnector(gateway: g)))));
    expect(find.byKey(const ValueKey('base.connectors.email.imap')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('base.connectors.email.address')), ' a@x.co ');
    await t.enterText(find.byKey(const ValueKey('base.connectors.email.password')), 'pw');
    await t.tap(find.byKey(const ValueKey('base.connectors.email.connect')));
    await t.pumpAndSettle();
    final (cmd, payload) = g.calls.last;
    expect(cmd, EmailConnector.connectCmd);
    expect(payload, {'email_address': 'a@x.co', 'password': 'pw'});
    expect(find.byKey(const ValueKey('base.connectors.email.imap')), findsOneWidget);
  });
}
