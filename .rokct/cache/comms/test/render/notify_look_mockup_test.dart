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

// RENDER_PROPOSAL=1 RENDER_ICONS=<dir>: a MOCKUP of comms_sdk's shared
// notification look (NotifyLook, Ray 2026-12-20: "Can that look be the
// standard all app use?") for two apps, dark theme only (Ray: "one theme is
// enough"). Android draws the real notice; this shows Ray today's plain
// notice above the new look, with each app's own launcher logo and small
// icon read from RENDER_ICONS (<app>_logo.png, <app>_small.png). The words
// are examples of what each app sends.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _back = Color(0xFF121416);
const _card = Color(0xFF1D2A2C);
const _text = Color(0xFFE3E8E8);
const _sub = Color(0xFFB3BDBD);

class _App {
  const _App(this.file, this.name, this.accent, this.title, this.body);
  final String file, name, title, body;
  final Color accent;
}

const _apps = [
  _App('supacharge', 'Supacharge', Color(0xFFE3E8E8), 'Task reminder', 'Hand in the Grade 10 maths homework'),
  _App('juvo', 'Juvo', Color(0xFFFF6600), 'Your order is on its way', 'Your driver is about 5 minutes away'),
];

final _images = <String, ImageProvider>{};

Widget _small(_App a, double size) => ColorFiltered(
      colorFilter: ColorFilter.mode(a.accent, BlendMode.srcIn),
      child: Image(image: _images['${a.file}_small']!, width: size, height: size),
    );

Widget _logo(_App a) => SizedBox(
      width: 56,
      height: 56,
      child: Stack(clipBehavior: Clip.none, children: [
        ClipOval(child: Image(image: _images['${a.file}_logo']!, width: 52, height: 52, fit: BoxFit.cover)),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _card, shape: BoxShape.circle, border: Border.all(color: _card, width: 2)),
            child: _small(a, 18),
          ),
        ),
      ]),
    );

Widget _notice(_App a, {required bool look}) {
  const t = TextStyle(color: _text, fontSize: 17, height: 1.35);
  const s = TextStyle(color: _sub, fontSize: 15);
  return Container(
    width: 520,
    padding: const EdgeInsets.fromLTRB(18, 16, 14, 18),
    decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(28)),
    child: look
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _logo(a),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: a.title, style: t.copyWith(fontWeight: FontWeight.w600, fontSize: 18)),
                    TextSpan(text: '  ·  ${a.name}  ·  now', style: s),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(a.body, style: t),
              ]),
            ),
            const Icon(Icons.keyboard_arrow_up, color: _sub),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _small(a, 18),
              const SizedBox(width: 8),
              Text('${a.name}  ·  now', style: s),
              const Spacer(),
              const Icon(Icons.keyboard_arrow_down, color: _sub),
            ]),
            const SizedBox(height: 8),
            Text(a.title, style: t.copyWith(fontWeight: FontWeight.w600)),
            Text(a.body, style: t),
          ]),
  );
}

Widget _page() => Container(
      color: _back,
      padding: const EdgeInsets.fromLTRB(28, 64, 28, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        for (final a in _apps) ...[
          Text('${a.name}: today', style: const TextStyle(color: _sub, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          _notice(a, look: false),
          const SizedBox(height: 18),
          Text('${a.name}: the shared look', style: const TextStyle(color: _sub, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          _notice(a, look: true),
          const SizedBox(height: 30),
        ],
      ]),
    );

void main() {
  final dir = Platform.environment['RENDER_ICONS'];
  if (Platform.environment['RENDER_PROPOSAL'] == null || dir == null) return;
  testWidgets('render the shared notification look', (t) async {
    await t.runAsync(() async {
      final root = Platform.environment['FLUTTER_ROOT'];
      final f = FontLoader('Roboto');
      for (final w in ['Regular', 'Medium', 'Bold']) {
        f.addFont(Future.value(ByteData.view(File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf').readAsBytesSync().buffer)));
      }
      await f.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync().buffer)));
      await icons.load();
      for (final a in _apps) {
        for (final k in ['logo', 'small']) {
          final p = MemoryImage(File('$dir/${a.file}_$k.png').readAsBytesSync());
          _images['${a.file}_$k'] = p;
        }
      }
    });
    t.view.physicalSize = const Size(576, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto'),
      home: RepaintBoundary(
        key: const ValueKey('shot'),
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(style: const TextStyle(fontFamily: 'Roboto'), child: _page()),
        ),
      ),
    ));
    await t.runAsync(() async {
      for (final p in _images.values) {
        await precacheImage(p, t.element(find.byKey(const ValueKey('shot'))));
      }
    });
    await t.pump();
    await t.runAsync(() async {
      final img = await t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot'))).toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/render').createSync(recursive: true);
      File('build/render/notify_look_dark.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
