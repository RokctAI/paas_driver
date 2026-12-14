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

import 'dart:convert';

import 'package:base_sdk/src/services/app_error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sent = <Map<String, dynamic>>[];

  setUp(() {
    sent.clear();
    AppErrorReporter.reset();
    AppErrorReporter.hubUrl = 'https://hub.example.com/';
    AppErrorReporter.app = 'sticks';
    AppErrorReporter.send = (url, body) async {
      expect(url.toString(), 'https://hub.example.com/api/method/api.errors.report_app');
      sent.add(jsonDecode(body) as Map<String, dynamic>);
    };
  });

  test('frames are file:function:line only', () {
    final frames = AppErrorReporter.framesOf(StackTrace.fromString(
        '#0      Brains.load (package:agent_sdk/src/x.dart:12:5)\n#1      <anonymous closure> (dart:async/zone.dart:7:1)'));
    expect(frames, ['package:agent_sdk/src/x.dart:Brains.load:12', 'dart:async/zone.dart:<anonymous closure>:7']);
  });

  test('a failed call is sent once, without its input', () async {
    AppErrorReporter.reportCall('rpc models/list', status: 500);
    AppErrorReporter.reportCall('rpc models/list', status: 500);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(sent, hasLength(1));
    expect(sent.single['where'], 'rpc models/list');
    expect(sent.single['status'], 500);
    expect(sent.single['kind'], 'api');
    expect(sent.single['app'], 'sticks');
  });

  test('no hub, no report', () async {
    AppErrorReporter.hubUrl = '';
    AppErrorReporter.reportCrash(StateError('x'), null);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(sent, isEmpty);
  });

  test('a crash names the screen and the widget to blame', () async {
    AppErrorReporter.screen = () => 'StickChatRoute';
    final details = FlutterErrorDetails(
      exception: FlutterError('A RenderFlex overflowed by 42 pixels on the bottom.'),
      informationCollector: () => [
        ErrorDescription('The relevant error-causing widget was:\n  Column Column:file:///app/lib/src/sticks/chat_page.dart:120:12'),
      ],
    );
    AppErrorReporter.reportCrash(details.exception, null, widget: AppErrorReporter.widgetOf(details));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    AppErrorReporter.screen = null;
    expect(sent.single['where'], 'screen StickChatRoute · widget Column lib/src/sticks/chat_page.dart:120');
  });
}
