// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/presentation/components/delete_account_sheet.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Widget host(VoidCallback onHeld) => ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, __) => MaterialApp(
      home: Scaffold(
        body: HoldToDeleteButton(
          key: const ValueKey('hold'),
          label: 'Hold to delete account',
          onHeld: onHeld,
        ),
      ),
    ),
  );

  testWidgets('a tap alone never deletes', (t) async {
    var held = 0;
    await t.pumpWidget(host(() => held++));
    await t.tap(find.byKey(const ValueKey('hold')));
    await t.pumpAndSettle();
    expect(held, 0);
  });

  testWidgets('holding until full deletes once', (t) async {
    var held = 0;
    await t.pumpWidget(host(() => held++));
    final g = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('hold'))),
    );
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(held, 1);
  });

  // The sheet opened from a button, as an app opens it; [result] gets what
  // showDeleteAccountSheet resolves to.
  Widget opener(
    Future<bool> Function(BuildContext ctx) open,
    List<bool> result,
  ) => ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, __) => MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () async => result.add(await open(ctx)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  Future<void> hold(WidgetTester t) async {
    final g = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('delete_account.hold'))),
    );
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await t.pumpAndSettle();
  }

  // Reads every key as itself, so the test sees which key was asked for; the
  // hold button gets a short word so its label fits the test font.
  String same(String key) =>
      key == TrKeys.holdToDeleteAccount || key == TrKeys.deletingYourAccount
      ? 'Hold'
      : key;

  testWidgets('with a password: the hold waits for it, a refusal says so, '
      'then the sheet closes with true', (t) async {
    final typed = <String>[];
    final result = <bool>[];
    var refuse = true;
    var buzzed = 0;
    await t.pumpWidget(
      opener(
        (ctx) => showDeleteAccountSheet(
          ctx,
          items: const [
            DeleteAccountItem(
              Icons.business,
              'company',
              'Services like {0} stop',
              subtitleArgs: ['ERP, CRM'],
            ),
          ],
          password: DeleteAccountPassword((pw) async {
            typed.add(pw);
            if (refuse) throw StateError('no');
          }),
          translate: same,
          buzz: () => buzzed++,
        ),
        result,
      ),
    );
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    expect(find.text('Services like ERP, CRM stop'), findsOneWidget);
    expect(find.text(TrKeys.deleteAccountPasswordToConfirm), findsOneWidget);

    // No password yet: holding does nothing.
    await hold(t);
    expect(typed, isEmpty);

    await t.enterText(
      find.byKey(const ValueKey('delete_account.password')),
      'pw',
    );
    await t.pump();
    await hold(t);
    expect(typed, ['pw']);
    expect(buzzed, 1);
    expect(
      find.byKey(const ValueKey('delete_account.problem')),
      findsOneWidget,
    );
    expect(result, isEmpty);

    refuse = false;
    await hold(t);
    expect(typed, ['pw', 'pw']);
    expect(find.byKey(const ValueKey('delete_account.sheet')), findsNothing);
    expect(result, [true]);
  });

  testWidgets('Keep my account closes with false', (t) async {
    final result = <bool>[];
    await t.pumpWidget(
      opener(
        (ctx) => showDeleteAccountSheet(
          ctx,
          items: const [deleteAccountSignInItem],
          onDelete: () async {},
          translate: same,
        ),
        result,
      ),
    );
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete_account.password')), findsNothing);
    await t.tap(find.byKey(const ValueKey('delete_account.keep')));
    await t.pumpAndSettle();
    expect(result, [false]);
  });

  testWidgets('with a look the sheet draws in it, as the shared sheets do', (
    t,
  ) async {
    const paper = Color(0xFFF4EEDF);
    const alert = Color(0xFFD7263D);
    final look = AppSheetLook(
      paper: paper,
      card: const Color(0xFFFFFFFF),
      rule: const Color(0xFF222222),
      ink: const Color(0xFF111111),
      ink2: const Color(0xFF333333),
      soft: const Color(0xFF777777),
      alert: alert,
      onInk: const Color(0xFFFFFFFF),
      head: (s, c) => TextStyle(fontSize: s, color: c),
      label: (s, c) => TextStyle(fontSize: s, color: c),
      body: (s, c) => TextStyle(fontSize: s, color: c),
    );
    await t.pumpWidget(
      opener(
        (ctx) => showDeleteAccountSheet(
          ctx,
          items: const [deleteAccountSignInItem],
          onDelete: () async {},
          look: look,
          translate: same,
        ),
        [],
      ),
    );
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    expect(find.byType(AppSheetTag), findsOneWidget);
    final keep = t.widget<AppSheetButton>(
      find.byKey(const ValueKey('delete_account.keep')),
    );
    expect(keep.kind, AppSheetButtonKind.outline);
    expect(
      find.byWidgetPredicate((w) => w is Material && w.color == paper),
      findsWidgets,
    );
  });

  testWidgets('without a look the app keeps its AppStyle sheet', (t) async {
    await t.pumpWidget(
      opener(
        (ctx) => showDeleteAccountSheet(
          ctx,
          items: const [deleteAccountSignInItem],
          onDelete: () async {},
          translate: same,
        ),
        [],
      ),
    );
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    expect(find.byType(AppSheetTag), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
    // The hold button's default haptic still fires.
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        calls.add('${c.method} ${c.arguments}');
        return null;
      },
    );
    await hold(t);
    expect(
      calls,
      contains('HapticFeedback.vibrate HapticFeedbackType.heavyImpact'),
    );
  });
}
