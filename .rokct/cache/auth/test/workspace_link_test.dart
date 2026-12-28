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

// Finding a business address by work email (queue item 156): the hub's
// email-code steps every app shares.

import 'package:auth_sdk/src/common/services/workspace_link.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<(String, Map<String, dynamic>)> calls;

  WorkspaceLink link(Object? Function(String cmd) answer) => WorkspaceLink(hub: (cmd, payload) async {
        calls.add((cmd, payload));
        final a = answer(cmd);
        if (a is Exception) throw a;
        return a;
      });

  DioException said(String words) {
    final o = RequestOptions(path: '/');
    return DioException(requestOptions: o, response: Response(requestOptions: o, statusCode: 417, data: {'message': words}));
  }

  setUp(() => calls = []);

  test('send asks the hub with the trimmed email; a sent code gives no site', () async {
    expect(await link((_) => {'status': 'sent'}).send(' ray@acme.co.za '), isNull);
    expect(calls.single.$1, 'control:link_workspace');
    expect(calls.single.$2, {'email': 'ray@acme.co.za'});
  });

  test('an email on the hub itself links at once', () async {
    final site = await link((_) => {
          'message': {'status': 'linked', 'site': 'https://platform.usesticks.com'}
        }).send('ray@hub.example');
    expect(site, Uri.parse('https://platform.usesticks.com'));
  });

  test('a linked answer that is not https gives no site', () async {
    expect(await link((_) => {'status': 'linked', 'site': 'http://platform.usesticks.com'}).send('a@b.co'), isNull);
  });

  test('a hub that does not answer is a failed send', () async {
    await expectLater(link((_) => Exception('offline')).send('a@b.co'),
        throwsA(isA<WorkspaceLinkException>().having((e) => e.reason, 'reason', WorkspaceLinkError.failed)));
  });

  test('the code gives the site', () async {
    final site = await link((_) => {'site': 'https://acme.rokct.test'}).redeem('ray@acme.co.za', code: ' 482913 ');
    expect(site, Uri.parse('https://acme.rokct.test'));
    expect(calls.single.$1, 'control:link_workspace_redeem');
    expect(calls.single.$2, {'email': 'ray@acme.co.za', 'code': '482913'});
  });

  test('the emailed link sends its token, not a code', () async {
    await link((_) => {'site': 'https://acme.rokct.test'}).redeem('ray@acme.co.za', token: 'tok123');
    expect(calls.single.$2, {'email': 'ray@acme.co.za', 'token': 'tok123'});
  });

  test('a site that is not https is refused', () async {
    await expectLater(link((_) => {'site': 'http://acme.rokct.test'}).redeem('a@b.co', code: '123456'),
        throwsA(isA<WorkspaceLinkException>()));
  });

  test('the hub says why a code was not taken', () async {
    Future<WorkspaceLinkError> reason(Object answer) async {
      try {
        await link((_) => answer).redeem('a@b.co', code: '123456');
      } on WorkspaceLinkException catch (e) {
        return e.reason;
      }
      fail('no error');
    }

    expect(await reason(said('That code is not right')), WorkspaceLinkError.wrongCode);
    expect(await reason(said('That code has run out')), WorkspaceLinkError.expired);
    expect(await reason(said('Something else')), WorkspaceLinkError.failed);
    expect(await reason(Exception('offline')), WorkspaceLinkError.failed);
  });

  test('the emailed link carries the email and token', () {
    final got = WorkspaceLink.fromLink(Uri.parse('usesticks://link-workspace?t=tok123&e=ray%40acme.co.za'));
    expect(got, (email: 'ray@acme.co.za', token: 'tok123'));
    expect(WorkspaceLink.fromLink(Uri.parse('usesticks://link-workspace?t=tok123')), isNull);
    expect(WorkspaceLink.fromLink(Uri.parse('usesticks://link-workspace?e=a%40b.co')), isNull);
  });

  test('only an address-shaped email is worth asking about', () {
    expect(WorkspaceLink.looksLikeEmail(' ray@acme.co.za '), isTrue);
    expect(WorkspaceLink.looksLikeEmail('not-an-email'), isFalse);
    expect(WorkspaceLink.looksLikeEmail('a@b'), isFalse);
  });
}
