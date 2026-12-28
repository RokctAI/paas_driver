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

// The shared "How is it going?" check-in (moved from the Sticks app,
// queue item 150): its timing, what it keeps, and the card.

import 'dart:math';

import 'package:base_sdk/base_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t0 = DateTime.utc(2026, 12, 19, 9);

Widget _host(Widget child) => ScreenUtilInit(
  designSize: const Size(375, 812),
  builder: (_, __) => MaterialApp(home: Scaffold(body: child)),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  group('when the card shows', () {
    test('first use: nothing yet, the first card is two days on', () {
      final (show, s) = CheckInRules.look(const CheckInState(), _t0, canShow: true);
      expect(show, isFalse);
      expect(s.firstSeen, _t0);
      expect(s.nextAt, _t0.add(const Duration(days: 2)));
    });

    test('due shows only when there is room, and is marked shown', () {
      final due = CheckInState(firstSeen: _t0, nextAt: _t0);
      final (busy, s1) = CheckInRules.look(due, _t0.add(const Duration(hours: 1)), canShow: false);
      expect(busy, isFalse);
      expect(s1.shownAt, isNull);
      final at = _t0.add(const Duration(hours: 2));
      final (show, s2) = CheckInRules.look(due, at, canShow: true);
      expect(show, isTrue);
      expect(s2.shownAt, at);
      expect(CheckInRules.look(s2, at.add(const Duration(hours: 3)), canShow: true).$1, isTrue);
    });

    test('left with no answer: ignored, back in a day or two', () {
      final up = CheckInState(firstSeen: _t0, nextAt: _t0, shownAt: _t0);
      final (show, s) = CheckInRules.look(up, _t0.add(CheckInRules.upFor), canShow: true);
      expect(show, isFalse);
      expect(s.shownAt, isNull);
      expect(s.nextAt!.difference(_t0).inMinutes, inInclusiveRange(1440, 2880));
    });

    test('closed: back in a day or two; answered: in a week or two', () {
      final up = CheckInState(firstSeen: _t0, nextAt: _t0, shownAt: _t0);
      for (var seed = 0; seed < 20; seed++) {
        final closed = CheckInRules.answered(up, null, _t0, random: Random(seed));
        expect(closed.shownAt, isNull);
        expect(closed.lastAnswer, isNull);
        expect(closed.nextAt!.difference(_t0).inMinutes, inInclusiveRange(1440, 2880));
        final good = CheckInRules.answered(up, CheckInAnswer.good, _t0, random: Random(seed));
        expect(good.lastAnswer, CheckInAnswer.good);
        expect(good.answeredAt, _t0);
        expect(good.nextAt!.difference(_t0).inMinutes, inInclusiveRange(10080, 20160));
      }
    });

    test('kept as the answer and times only', () {
      final s = CheckInState(firstSeen: _t0, nextAt: _t0, lastAnswer: CheckInAnswer.fine, answeredAt: _t0, ratingAsked: true);
      expect(CheckInState.fromJson(s.toJson()), s);
      expect(s.toJson().keys, unorderedEquals(['first', 'next', 'answer', 'answered_at', 'rating_asked']));
      expect(CheckInState.fromJson('junk'), const CheckInState());
    });

    test('only Good and Fine ask for a rating, and only once ever', () {
      expect(CheckInAnswer.values.where((a) => a.asksForRating), [CheckInAnswer.good, CheckInAnswer.fine]);
      const fresh = CheckInState();
      expect(CheckInRules.asksForRating(fresh, CheckInAnswer.good), isTrue);
      expect(CheckInRules.asksForRating(fresh, CheckInAnswer.bad), isFalse);
      expect(CheckInRules.asksForRating(fresh, null), isFalse);
      expect(CheckInRules.asksForRating(const CheckInState(ratingAsked: true), CheckInAnswer.fine), isFalse);
    });

    test('off a phone there is no store prompt', () async {
      expect(await CheckInRating.ask(), isFalse);
    });
  });

  group('the card', () {
    Future<List<CheckInAnswer?>> pump(WidgetTester t, {bool thanked = false}) async {
      final got = <CheckInAnswer?>[];
      await t.pumpWidget(_host(CheckInCard(appName: 'Sticks', thanked: thanked, keyPrefix: 'x', onAnswer: got.add)));
      return got;
    }

    testWidgets('asks with the app name and answers', (t) async {
      final got = await pump(t);
      expect(find.text('How is it going?'), findsOneWidget);
      expect(find.text('Tell us how Sticks is working for you.'), findsOneWidget);
      for (final w in ['Good', 'Fine', 'Bad']) {
        expect(find.text(w), findsOneWidget);
      }
      await t.tap(find.byKey(const ValueKey('x.fine')));
      await t.tap(find.byKey(const ValueKey('x.close')));
      expect(got, [CheckInAnswer.fine, null]);
    });

    testWidgets('thanked: only the thanks, no answers or close', (t) async {
      await pump(t, thanked: true);
      expect(find.text('Thanks for telling us.'), findsOneWidget);
      expect(find.byKey(const ValueKey('x.good')), findsNothing);
      expect(find.byKey(const ValueKey('x.close')), findsNothing);
    });

    testWidgets('draws in the look it is given', (t) async {
      final look = AppSheetLook.fromAppStyle(Brightness.light);
      const card = Color(0xFF123456);
      final mine = AppSheetLook(
        paper: look.paper,
        card: card,
        rule: look.rule,
        ink: look.ink,
        ink2: look.ink2,
        soft: look.soft,
        alert: look.alert,
        onInk: look.onInk,
        head: look.head,
        label: look.label,
        body: look.body,
      );
      await t.pumpWidget(_host(CheckInCard(appName: 'A', look: mine, onAnswer: (_) {})));
      final box = t.widget<Container>(find.byKey(const ValueKey('check_in'))).decoration! as BoxDecoration;
      expect(box.color, card);
    });
  });
}
