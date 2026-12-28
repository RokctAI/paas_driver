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

// The two-factor code sheet (queue item 155): the code it gives back, the
// set-up link on the first sign-in, and the line for a refused code.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/services/bundled_translations.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/presentation/pages/auth/login/two_factor_code_sheet.dart';
import 'package:auth_sdk/src/translations/auth_en_translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? clipboard;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    BundledTranslations.register('en', kAuthEnTranslations);
    clipboard = null;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('sms_autofill'), (_) async => null);
    // No authenticator app takes the link here.
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'), (_) async => false);
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String?;
      return null;
    });
  });

  Future<Future<String?>> open(WidgetTester tester, {String? setupUri, String? error}) async {
    late Future<String?> result;
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => result = askTwoFactorCode(context, setupUri: setupUri, error: error),
            child: const Text('open'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('asks for the code from the authenticator app', (tester) async {
    await open(tester);
    expect(find.byKey(TwoFactorCodeSheet.sheetKey), findsOneWidget);
    expect(find.text('Enter your code'), findsOneWidget);
    expect(find.text('Type the 6-digit code from your authenticator app.'), findsOneWidget);
    expect(find.byKey(TwoFactorCodeSheet.setupKey), findsNothing);
    expect(find.byKey(TwoFactorCodeSheet.errorKey), findsNothing);
  });

  testWidgets('six digits give the code back', (tester) async {
    final result = await open(tester);
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pumpAndSettle();
    expect(await result, '123456');
    expect(find.byKey(TwoFactorCodeSheet.sheetKey), findsNothing);
  });

  testWidgets('fewer than six digits keep Sign in off', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, '123');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TwoFactorCodeSheet.sendKey));
    await tester.pumpAndSettle();
    expect(find.byKey(TwoFactorCodeSheet.sheetKey), findsOneWidget);
  });

  testWidgets('the first sign-in offers the set-up link, copied where no app takes it', (tester) async {
    await open(tester, setupUri: 'otpauth://totp/a?secret=X');
    expect(find.text('Add this account to your authenticator app first, also when it has an older entry for it. Then type the 6-digit code of the new entry.'),
        findsOneWidget);
    await tester.tap(find.byKey(TwoFactorCodeSheet.setupKey));
    await tester.pumpAndSettle();
    // No authenticator app in a test: the link is copied instead.
    expect(find.byKey(TwoFactorCodeSheet.copiedKey), findsOneWidget);
    expect(clipboard, 'otpauth://totp/a?secret=X');
  });

  testWidgets('a wrong code while setting up says an older entry no longer counts', (tester) async {
    const setup = 'otpauth://totp/a?secret=X';
    final line = twoFactorWrongCodeText(setupUri: setup);
    expect(line, contains("An older entry no longer counts"));
    expect(twoFactorWrongCodeText(), "That code didn't work. Try the newest one.");
    await open(tester, setupUri: setup, error: line);
    expect(find.text(line), findsOneWidget);
    expect(find.byKey(TwoFactorCodeSheet.setupKey), findsOneWidget);
  });

  testWidgets('a refused code shows its line', (tester) async {
    await open(tester, error: "That code didn't work. Try the newest one.");
    expect(find.byKey(TwoFactorCodeSheet.errorKey), findsOneWidget);
    expect(find.text("That code didn't work. Try the newest one."), findsOneWidget);
  });
}
