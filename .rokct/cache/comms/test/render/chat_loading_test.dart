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

// The chat while its messages load: bubbles from both sides, never a spinner
// (Ray, 2026-12-22: "no spinners, shimmers only"). With RENDER_BUILT=1 it
// also draws chat_loading.png to build/render.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:base_sdk/src/presentation/components/loading/skeleton.dart';
import 'package:comms_sdk/src/common/presentation/pages/chat/chat/widgets/chat_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a chat that loads shows bubbles from both sides', (t) async {
    t.view.physicalSize = const Size(780, 1520);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(ScreenUtilInit(
      designSize: const Size(390, 760),
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const RepaintBoundary(
          key: ValueKey('shot'),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: ChatItemsSkeleton(),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final bubbles = find.byWidgetPredicate(
        (w) => w is SkeletonBox && (w.height ?? 0) > 40);
    expect(bubbles, findsWidgets);
    final lefts = {
      for (final e in bubbles.evaluate())
        t.getTopLeft(find.byWidget(e.widget)).dx < 30
    };
    expect(lefts, {true, false}, reason: 'theirs on the left, mine on the right');

    if (Platform.environment['RENDER_BUILT'] == null) return;
    await t.runAsync(() async {
      final img = await t
          .renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('shot')))
          .toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/render').createSync(recursive: true);
      File('build/render/chat_loading.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
