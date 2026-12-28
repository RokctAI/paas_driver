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


// The one read of a site's privacy policy (queue item 152): comms keeps the
// api.page.get_page read and the HTML to Markdown step for every app.
import 'package:comms_sdk/comms_sdk.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const _policy = """
<h1>How we look after your data</h1>
<p>This is a sample policy for the test. We share your messages with the services listed on <strong>AI data sharing</strong>, only after you <em>allow</em> them.</p>
<h2>What we keep</h2>
<ul><li>Your chats</li><li>What you saved</li></ul>
<p>Questions go to <a href="mailto:privacy@example.com">our privacy team</a> &amp; we answer within 30 days.<br>Thank you.</p>
""";

void main() {
  test('reads the site\'s policy page and gives it as Markdown', () async {
    final asked = <(String, Map<String, dynamic>)>[];
    final page = await PolicyReader(call: (cmd, p) async {
      asked.add((cmd, p));
      return {'message': {'translation': {'title': ' Privacy policy ', 'description': _policy}}};
    }).load();
    expect(asked.single.$1, 'api.page.get_page');
    expect(asked.single.$2, {'route': 'policy'});
    expect(page!.title, 'Privacy policy');
    expect(page.text, startsWith('## How we look after your data'));
    expect(page.text, contains('\n## What we keep\n'));
  });

  test('an answer without the message wrapper reads the same', () async {
    final page = await PolicyReader(call: (cmd, p) async => {'translation': {'title': 'Privacy', 'description': '<p>Short.</p>'}}).load();
    expect(page!.text, 'Short.');
  });

  test('no policy published (404, 403 or not found) gives null', () async {
    for (final code in [404, 403]) {
      final opts = RequestOptions(path: '/api/method/api.page.get_page');
      final err = DioException(requestOptions: opts, type: DioExceptionType.badResponse, response: Response(requestOptions: opts, statusCode: code));
      expect(await PolicyReader(call: (cmd, p) async => throw err).load(), isNull, reason: '$code');
    }
    expect(await PolicyReader(call: (cmd, p) async => throw Exception('HttpError 404: Web Page policy not found')).load(), isNull);
    expect(await PolicyReader(call: (cmd, p) async => {'translation': {'title': 'Privacy', 'description': '  '}}).load(), isNull);
    expect(await PolicyReader(call: (cmd, p) async => {'message': 'nothing'}).load(), isNull);
  });

  test('other failures are not hidden', () async {
    final opts = RequestOptions(path: '/api/method/api.page.get_page');
    final err = DioException(requestOptions: opts, type: DioExceptionType.badResponse, response: Response(requestOptions: opts, statusCode: 500));
    expect(PolicyReader(call: (cmd, p) async => throw err).load(), throwsA(isA<DioException>()));
    expect(PolicyReader(call: (cmd, p) async => throw Exception('connection refused')).load(), throwsException);
  });

  test('fetch gives the page as the site answered, for getPolicy', () async {
    final out = await PolicyReader(call: (cmd, p) async => {'message': {'translation': {'title': 'T'}}}).fetch();
    expect(out, {'translation': {'title': 'T'}});
  });

  test('the page\'s HTML reads as Markdown', () {
    final md = PolicyReader.markdownOf(_policy);
    expect(md, startsWith('## How we look after your data'));
    expect(md, contains('**AI data sharing**'));
    expect(md, contains('*allow*'));
    expect(md, contains('- Your chats\n- What you saved'));
    expect(md, contains('[our privacy team](mailto:privacy@example.com) & we answer within 30 days.\nThank you.'));
    expect(md, isNot(contains('<')));
  });
}
