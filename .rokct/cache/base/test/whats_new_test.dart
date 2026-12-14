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
import 'dart:typed_data';

import 'package:base_sdk/src/presentation/components/whats_new_sheet.dart' show NoteText;
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/whats_new.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Bundle extends CachingAssetBundle {
  final String? body;
  _Bundle(this.body);
  @override
  Future<ByteData> load(String key) async {
    if (body == null || key != WhatsNew.asset) throw FlutterError('missing');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(body!)));
  }
}

String _note(String v) => jsonEncode({'version': v, 'notes': 'Faster lessons.'});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  test('no packed note shows nothing', () async {
    expect(await WhatsNew.due(bundle: _Bundle(null), build: '1'), isNull);
  });

  test('fresh install records the version and shows nothing', () async {
    expect(await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '1'), isNull);
    expect(LocalStorage.getJson(WhatsNew.storageKey)?['seen'], '2.8.13+1');
  });

  test('an update shows its own note once', () async {
    await WhatsNew.due(bundle: _Bundle(_note('2.8.12')), build: '1');
    final note = await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '1');
    expect(note?.version, '2.8.13');
    expect(note?.notes, 'Faster lessons.');
    expect(await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '1'), isNull);
  });

  test('a rebuild of the same version shows its note once', () async {
    await WhatsNew.due(bundle: _Bundle(_note('2.8.12')), build: '1');
    await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '2');
    expect(await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '3'),
        isNotNull);
    expect(await WhatsNew.due(bundle: _Bundle(_note('2.8.13')), build: '3'),
        isNull);
  });

  test('a heading with nothing under it is hidden', () {
    const note = '## Added\n- A new thing\n## Fixed\n## Changed\n- Another\n## Removed\n';
    expect(NoteText.visibleLines(note), ['## Added', '- A new thing', '## Changed', '- Another']);
    expect(NoteText.visibleLines('## Only\n'), isEmpty);
    expect(NoteText.visibleLines('Plain words.\n- A bullet'), ['Plain words.', '- A bullet']);
  });

  group('server note', () {
    String body(String id) => jsonEncode({'message': {'note': {'id': id, 'title': 'Quiet hours', 'notes': 'Pick quiet hours.'}}});
    Future<WhatsNewNote?> due(String? raw, {List<Uri>? asked}) =>
        WhatsNew.serverDue(hub: 'https://hub.example/', app: 'sticks', fetch: (u) async {
          asked?.add(u);
          return raw;
        });

    test('first id is only recorded, a new id shows once', () async {
      final asked = <Uri>[];
      expect(await due(body('a'), asked: asked), isNull);
      expect(asked.single.toString(), 'https://hub.example/api/method/api.whats_new.server?app=sticks');
      final n = await due(body('b'));
      expect(n?.serverTitle, 'Quiet hours');
      expect(n?.notes, 'Pick quiet hours.');
      expect(await due(body('b')), isNull);
    });

    test('no note, bad body or no hub shows nothing', () async {
      expect(await due(jsonEncode({'message': {'note': null}})), isNull);
      expect(await due('not json'), isNull);
      expect(await due(null), isNull);
      expect(await WhatsNew.serverDue(hub: '', fetch: (_) async => body('x')), isNull);
    });
  });
}
