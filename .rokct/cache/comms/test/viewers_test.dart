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

// The Markdown and PDF viewers, first built in the Sticks app (queue items
// 162 and 295).

import 'package:base_sdk/base_sdk.dart';
import 'package:comms_sdk/comms_sdk.dart';
import 'package:comms_sdk/src/common/presentation/viewers/viewer_words.dart';
import 'package:comms_sdk/src/translations/comms_af_translations.dart';
import 'package:comms_sdk/src/translations/comms_en_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's look with plain fonts, so no font is fetched.
final _look = () {
  final l = AppSheetLook.fromAppStyle(Brightness.light);
  TextStyle plain(double s, Color c) => TextStyle(fontSize: s, color: c);
  return AppSheetLook(paper: l.paper, card: l.card, rule: l.rule, ink: l.ink, ink2: l.ink2, soft: l.soft, alert: l.alert, onInk: l.onInk, head: plain, label: plain, body: plain);
}();

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => MaterialApp(
        theme: ThemeData(extensions: [_look]),
        home: Scaffold(body: child),
      ),
    );

List<(String, String)> _links(String text, {ValueChanged<String>? onPath}) {
  final out = <(String, String)>[];
  AppMarkdown.inlineForTest(text, onPath: onPath).visitChildren((s) {
    if (s is TextSpan && s.recognizer != null) out.add((s.text ?? '', AppMarkdown.lastHref[s.recognizer!]!));
    return true;
  });
  return out;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    // As comms' boot hooks do in an app.
    BundledTranslations.register('en', kCommsEnTranslations);
    BundledTranslations.register('af', kCommsAfTranslations);
  });
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  test('the viewers ship their words in English and Afrikaans', () {
    for (final k in [ViewerWords.copied, ViewerWords.pdfXPages, ViewerWords.pdfOpen]) {
      expect(kCommsEnTranslations[k], isNotEmpty, reason: k);
      expect(kCommsAfTranslations[k], isNotEmpty, reason: k);
    }
  });

  group('AppMarkdown', () {
    testWidgets('shows the words formatted, without the Markdown marks', (t) async {
      await t.pumpWidget(_host(const AppMarkdown('## Garages\n**Johannesburg Auto**\n- **Address:** 12 Main Road\n- Open `08:00`\n> a quote\n\n| A | B |\n|---|---|\n| 1 | 2 |')));
      expect(find.byKey(const ValueKey('markdown')), findsOneWidget);
      expect(find.text('Garages'), findsOneWidget);
      expect(find.textContaining('**', findRichText: true), findsNothing);
      expect(find.textContaining('##', findRichText: true), findsNothing);
      expect(find.text('•'), findsNWidgets(2));
      expect(find.byType(Table), findsOneWidget);
      expect(find.byType(SelectionArea), findsOneWidget);
    });

    testWidgets('a code block has a copy button that copies it', (t) async {
      final copied = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await t.pumpWidget(_host(const AppMarkdown('Run this:\n```\nnpm run build\n```', selectable: false)));
      expect(find.byType(SelectionArea), findsNothing);
      await t.tap(find.byKey(const ValueKey('markdown.copy_code')));
      await t.pump();
      expect(copied, ['npm run build']);
      expect(find.text('Copied'), findsOneWidget);
    });

    testWidgets("the app's own words are used when it gives them", (t) async {
      await t.pumpWidget(_host(AppMarkdown('```\nx\n```', translate: (k) => 'app:$k')));
      final b = t.widget<IconButton>(find.byKey(const ValueKey('markdown.copy_code')));
      expect(b.tooltip, 'app:${TrKeys.copyCode}');
    });

    test('links are found as WhatsApp finds them', () {
      expect(_links('see https://example.com/deal. or shop.co.za/x, mail ada@x.co.za'), [
        ('https://example.com/deal', 'https://example.com/deal'),
        ('shop.co.za/x', 'https://shop.co.za/x'),
        ('ada@x.co.za', 'mailto:ada@x.co.za'),
      ]);
      expect(_links('call 082 898 3968, not 2026-12-20 or setup.py'), [('082 898 3968', 'tel:0828983968')]);
      expect(_links('[the site](https://x.co.za)'), [('the site', 'https://x.co.za')]);
      expect(_links('[bad](javascript:alert(1))'), isEmpty);
    });

    test('a file path is a link only when the app takes it', () {
      expect(_links('saved bots/b1/report.pdf'), isEmpty);
      final tapped = <String>[];
      expect(_links('saved bots/b1/report.pdf and `my notes/a b.md`', onPath: tapped.add),
          [('bots/b1/report.pdf', 'file:bots/b1/report.pdf'), ('my notes/a b.md', 'file:my notes/a b.md')]);
      expect(AppMarkdown.isPath('~/notes.md'), isTrue);
      expect(AppMarkdown.isPath('notes'), isFalse);
    });

    test('plain words and Markdown files', () {
      expect(
        AppMarkdown.plainText('## Garage\n**Johannesburg Auto** is _open_\n- **Phone:** `082`\n> see [site](https://x.co.za)\n```\ncode\n```\n| A | B |\n|---|---|\n| 1 | 2 |'),
        'Garage\nJohannesburg Auto is open\nPhone: 082\nsee site\ncode\nA  B\n1  2',
      );
      expect(AppMarkdown.isMarkdown('Notes.MD', ''), isTrue);
      expect(AppMarkdown.isMarkdown('x', 'text/markdown'), isTrue);
      expect(AppMarkdown.isMarkdown('x.txt', 'text/plain'), isFalse);
    });

    test('a long blob is read quickly', () {
      final blob = List.filled(20000, 'aB3+/').join();
      final w = Stopwatch()..start();
      AppMarkdown.inlineForTest('data: $blob end');
      expect(w.elapsed, lessThan(const Duration(seconds: 2)));
    });
  });

  group('AppPdfCard', () {
    testWidgets('shows the first page and the page count; tapping opens it', (t) async {
      final page = await t.runAsync(() => createTestImage(width: 60, height: 80));
      var opened = 0;
      await t.pumpWidget(_host(AppPdfCard(
        name: 'bid-pack.pdf',
        load: () async => [37, 80, 68, 70],
        readFirstPage: (bytes) async => (page: page!, pages: 4),
        onOpen: () => opened++,
        unreadable: const Text('chip'),
      )));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.byType(RawImage), findsOneWidget);
      expect(find.text('bid-pack.pdf'), findsOneWidget);
      expect(find.text('PDF · 4 pages'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pdf.card')));
      await t.tap(find.byKey(const ValueKey('pdf.card.open')));
      expect(opened, 2);
      expect(AppPdfCard.isPdf('A.PDF'), isTrue);
      expect(AppPdfCard.isPdf('a.png'), isFalse);
    });

    testWidgets('a file that cannot be read or fetched shows the fallback', (t) async {
      for (final load in [() async => <int>[1], () async => throw StateError('gone')]) {
        await t.pumpWidget(_host(AppPdfCard(
          key: UniqueKey(),
          name: 'broken.pdf',
          load: load,
          readFirstPage: (bytes) async => null,
          onOpen: () {},
          unreadable: const Text('chip'),
        )));
        expect(find.text('PDF'), findsOneWidget, reason: 'a blank sheet while it loads');
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
        expect(find.text('chip'), findsOneWidget);
        expect(find.byKey(const ValueKey('pdf.card')), findsNothing);
      }
    });
  });
}
