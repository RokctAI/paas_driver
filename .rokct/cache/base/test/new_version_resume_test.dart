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
import 'dart:convert';

import 'package:base_sdk/src/presentation/components/new_version_sheet.dart';
import 'package:base_sdk/src/services/new_version.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The new-version check runs on a cold start AND when the app comes back to
/// the foreground (Ray 2026-12-12: v1.2.27 was never offered to a
/// backgrounded v1.2.26), at most every [NewVersionSheet.resumeEvery], and
/// never stacks a second prompt.
void main() {
  late int calls;
  String latest = 'v1.2.13';

  Map<String, dynamic> release(String tag) => {
        'tag_name': tag,
        'html_url': 'https://github.com/o/r/releases/tag/$tag',
        'prerelease': false,
        'draft': false,
        'body': '',
        'assets': [
          {'name': 'app-$tag.apk', 'browser_download_url': 'https://x/app.apk'},
        ],
      };

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    calls = 0;
    latest = 'v1.2.13';
    NewVersionSheet.resetChecks();
    NewVersionSheet.resumeEvery = const Duration(minutes: 30);
    NewVersionSheet.repo = 'o/r';
    NewVersionCheck.platform = () => 'android';
    NewVersionCheck.identity = () async => (version: '1.2.13', installer: null);
    NewVersionCheck.client = MockClient((_) async {
      calls++;
      return http.Response(jsonEncode(release(latest)), 200);
    });
  });

  tearDown(() {
    NewVersionSheet.resetChecks();
    NewVersionCheck.reset();
  });

  Future<BuildContext> app(WidgetTester t) async {
    late BuildContext ctx;
    await t.pumpWidget(ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => MaterialApp(home: Builder(builder: (c) {
              ctx = c;
              return const SizedBox();
            }))));
    return ctx;
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> resume(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t);
  }

  testWidgets('cold start checks once', (t) async {
    final ctx = await app(t);
    unawaited(NewVersionSheet.maybeShow(ctx));
    await settle(t);
    expect(calls, 1);
  });

  testWidgets('resume within the throttle does not check again', (t) async {
    final ctx = await app(t);
    unawaited(NewVersionSheet.maybeShow(ctx));
    await settle(t);
    await resume(t);
    expect(calls, 1);
  });

  testWidgets('resume after the throttle checks again', (t) async {
    final ctx = await app(t);
    unawaited(NewVersionSheet.maybeShow(ctx));
    await settle(t);
    NewVersionSheet.resumeEvery = Duration.zero;
    await resume(t);
    expect(calls, 2);
  });

  testWidgets('no resume check before the first cold-start check', (t) async {
    await app(t);
    await resume(t);
    expect(calls, 0);
  });

  testWidgets('a newer release on resume opens one sheet, never two', (t) async {
    final ctx = await app(t);
    unawaited(NewVersionSheet.maybeShow(ctx));
    await settle(t);
    expect(find.byType(NewVersionSheet), findsNothing);
    latest = 'v1.2.14';
    NewVersionSheet.resumeEvery = Duration.zero;
    await resume(t);
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(NewVersionSheet), findsOneWidget);
    await resume(t);
    await t.pump(const Duration(milliseconds: 500));
    expect(calls, 3);
    expect(find.byType(NewVersionSheet), findsOneWidget);
  });
}
