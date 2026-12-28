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

// The connection dot, moved from the Sticks app (queue item 162).

import 'package:base_sdk/base_sdk.dart';
import 'package:flutter/material.dart';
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

Widget _host(Widget child, {bool still = false}) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => MaterialApp(
        theme: ThemeData(extensions: [_look]),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  group('AppConnectionDot', () {
    testWidgets('green and still while online, red and blinking while not, with the count waiting', (t) async {
      final online = ValueNotifier(true);
      final waiting = ValueNotifier(0);
      await t.pumpWidget(_host(Center(child: AppConnectionDot(online: online, waiting: waiting, onColor: const Color(0xFF3A8F5C)))));
      await t.pump();
      final on = t.widget<Container>(find.byKey(const ValueKey('connection.on')));
      expect((on.decoration! as BoxDecoration).color, const Color(0xFF3A8F5C));
      expect(find.byKey(const ValueKey('connection.waiting')), findsNothing);
      expect(t.getSemantics(find.byKey(const ValueKey('connection'))).label, 'Online');
      expect(t.hasRunningAnimations, isFalse);

      online.value = false;
      waiting.value = 2;
      await t.pump();
      await t.pump();
      expect(find.byKey(const ValueKey('connection.off')), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(t.getSemantics(find.byKey(const ValueKey('connection'))).label, 'Offline, 2 waiting to send');
      expect(t.hasRunningAnimations, isTrue);

      online.value = true;
      await t.pump();
      await t.pump();
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('stays still with animations off, and takes its own keys', (t) async {
      await t.pumpWidget(_host(AppConnectionDot(online: ValueNotifier(false), keyPrefix: 'app.connection'), still: true));
      await t.pump();
      await t.pump();
      expect(find.byKey(const ValueKey('app.connection.off')), findsOneWidget);
      expect(t.hasRunningAnimations, isFalse);
    });
  });
}
