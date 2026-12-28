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

// The small shimmer on the buttons people press, for the PR's picture:
// before (the label) and while it waits. RENDER_BUILT=1 writes it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:base_sdk/src/presentation/components/loading/skeleton.dart';

void main() {
  testWidgets('a pressed button, a row action and a saving line shimmer', (WidgetTester t) async {
    final bool picture = Platform.environment['RENDER_BUILT'] != null;
    if (picture) {
      await t.runAsync(() async {
        final FontLoader roboto = FontLoader('Roboto');
        for (final String w in <String>['Regular', 'Medium', 'Bold']) {
          roboto.addFont(Future<ByteData>.value(ByteData.view(File(
                  '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-$w.ttf')
              .readAsBytesSync()
              .buffer)));
        }
        await roboto.load();
      });
    }
    t.view.physicalSize = const Size(1080, 1440);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    Widget row(String name, Widget waiting) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(children: <Widget>[
            Expanded(child: Text(name, style: const TextStyle(fontSize: 15))),
            SizedBox(width: 150, child: Center(child: waiting)),
          ]),
        );
    await t.pumpWidget(RepaintBoundary(
      key: const ValueKey<String>('shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto', colorSchemeSeed: const Color(0xFF2E6B47)),
        home: Scaffold(
          // Scrolls, because the test font is wider than Roboto and wraps the
          // labels past the frame when no picture is being made.
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              const Text('While it waits', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 22),
              row('Save, on a filled button', FilledButton(onPressed: () {}, child: const ShimmerMark())),
              row('Continue, on an outlined button', OutlinedButton(onPressed: () {}, child: const ShimmerMark())),
              row('Send, on a dark button', FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C1C1C)),
                  onPressed: () {},
                  child: const ShimmerMark(color: Color(0xFFFFFFFF)))),
              row('A button that is switched off', const FilledButton(onPressed: null, child: ShimmerMark())),
              row('Refresh, in place of its icon', const ShimmerMark(width: 20)),
              const Text('A line under a form while it saves', style: TextStyle(fontSize: 15)),
              const SizedBox(height: 12),
              const ShimmerMark(width: double.infinity, height: 3, color: Color(0xFF2E6B47)),
            ]),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byType(ShimmerMark), findsNWidgets(6));
    expect(t.takeException(), isNull);
    if (picture) {
      await t.runAsync(() async {
        final ui.Image img = await t
            .renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey<String>('shot')))
            .toImage(pixelRatio: 3);
        final ByteData? bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory('build/render').createSync(recursive: true);
        File('build/render/shimmer_marks.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
