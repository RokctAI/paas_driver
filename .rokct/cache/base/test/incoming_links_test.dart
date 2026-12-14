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

import 'dart:async';

import 'package:base_sdk/base_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<Uri> links;

  setUp(() async {
    await IncomingLinks.reset();
    links = StreamController<Uri>();
    IncomingLinks.start(source: links.stream);
  });

  test('action is the scheme host, or the first https path segment', () {
    expect(IncomingLinks.actionOf(Uri.parse('usesticks://link-workspace?t=a')), 'link-workspace');
    expect(IncomingLinks.actionOf(Uri.parse('https://x.com/link-workspace?t=a')), 'link-workspace');
    expect(IncomingLinks.actionOf(Uri.parse('https://x.com/')), '');
  });

  test('a link that came before its listener is handed over once', () async {
    links.add(Uri.parse('usesticks://link-workspace?t=early'));
    await Future<void>.delayed(Duration.zero);
    final got = <String>[];
    IncomingLinks.listen('link-workspace', (u) => got.add(u.queryParameters['t']!));
    await Future<void>.delayed(Duration.zero);
    expect(got, ['early']);
    final again = <String>[];
    IncomingLinks.listen('link-workspace', (u) => again.add('x'));
    await Future<void>.delayed(Duration.zero);
    expect(again, isEmpty);
  });

  test('live links reach listeners of their action only, until they stop', () async {
    final a = <Uri>[], b = <Uri>[];
    final stopA = IncomingLinks.listen('link-workspace', a.add);
    IncomingLinks.listen('other', b.add);
    links.add(Uri.parse('usesticks://link-workspace?t=1'));
    await Future<void>.delayed(Duration.zero);
    stopA();
    links.add(Uri.parse('usesticks://link-workspace?t=2'));
    await Future<void>.delayed(Duration.zero);
    expect(a.length, 1);
    expect(b, isEmpty);
  });
}
