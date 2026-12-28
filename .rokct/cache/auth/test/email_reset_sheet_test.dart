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

// "Forgot password?" by email, in every app (queue item 455): the email, the
// mailed code with a new password, then back to sign in. The same steps and
// words as the website's page (queue item 446).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/domain/interface/auth.dart';
import 'package:base_sdk/src/domain/interface/settings.dart';
import 'package:base_sdk/src/domain/interface/user.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/models/models.dart';
import 'package:base_sdk/src/navigation/app_routes.dart';
import 'package:base_sdk/src/presentation/components/loading.dart';
import 'package:base_sdk/src/services/bundled_translations.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/domain/interface/email_password_reset.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/login_screen.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/reset/email_reset_sheet.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/reset/reset_password_page.dart';
import 'package:auth_sdk/src/common/services/entry_config.dart';
import 'package:auth_sdk/src/translations/auth_en_translations.dart';

class _Auth implements AuthRepositoryFacade, EmailPasswordReset {
  final sent = <String>[];
  final saved = <(String, String, String)>[];
  int? sendFails, saveFails;
  Completer<void>? wait;

  @override
  Future<ApiResult<RegisterResponse>> forgotPassword({required String email}) async {
    sent.add(email);
    await wait?.future;
    final s = sendFails;
    return s == null ? ApiResult.success(data: RegisterResponse()) : ApiResult.failure(error: 'x', statusCode: s);
  }

  @override
  Future<ApiResult<void>> resetPasswordWithCode({required String email, required String verifyCode, required String password}) async {
    saved.add((email, verifyCode, password));
    final s = saveFails;
    return s == null ? const ApiResult.success(data: null) : ApiResult.failure(error: 'x', statusCode: s);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('AuthRepositoryFacade.${i.memberName}');
}

class _User implements UserRepositoryFacade {
  int loggedOut = 0;

  @override
  Future<ApiResult<dynamic>> logoutAccount({required String fcm}) async {
    loggedOut++;
    return const ApiResult.success(data: null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('UserRepositoryFacade.${i.memberName}');
}

class _Settings implements SettingsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('SettingsRepositoryFacade.${i.memberName}');
}

class _Routes implements AppRoutes {
  int login = 0;

  @override
  Future<Object?> replaceLoginRoute(BuildContext context) async {
    login++;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('AppRoutes.${i.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late _User user;
  late _Routes routes;
  late List<String> radio;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    BundledTranslations.register('en', kAuthEnTranslations);
    auth = _Auth();
    user = _User();
    routes = _Routes();
    radio = ['wifi'];
    AppRoutes.I = routes;
    getIt
      ..registerSingleton<AuthRepositoryFacade>(auth)
      ..registerSingleton<UserRepositoryFacade>(user)
      ..registerSingleton<SettingsRepositoryFacade>(_Settings());
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('sms_autofill'), (_) async => null);
    // setToken clears the refresh token kept there.
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'), (call) async => call.method == 'check' ? radio : null);
  });
  tearDown(() async {
    AuthEntryConfig.reset();
    await getIt.reset();
  });

  Future<void> open(WidgetTester tester, Widget sheet) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(home: Scaffold(body: sheet)),
      ),
    ));
    await tester.pump();
  }

  // The button and the resend shimmer while they wait, so nothing settles.
  Future<void> go(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder box(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(TextField));

  Future<void> toCode(WidgetTester tester, {String email = 'thandi@sunny.example'}) async {
    await tester.enterText(box(EmailResetSheet.emailKey), email);
    await tester.tap(find.byKey(EmailResetSheet.sendKey));
    await go(tester);
  }

  Future<void> save(WidgetTester tester, {String code = '482915', String password = 'a-new-password'}) async {
    await tester.enterText(box(EmailResetSheet.codeKey), code);
    await tester.enterText(box(EmailResetSheet.passwordKey), password);
    await go(tester);
    await tester.tap(find.byKey(EmailResetSheet.saveKey));
    await go(tester);
  }

  testWidgets('email, then the code and a new password, then saved', (tester) async {
    await open(tester, const EmailResetSheet());
    expect(find.text('Choose a new password'), findsOneWidget);
    await toCode(tester, email: ' thandi@sunny.example ');
    expect(auth.sent, ['thandi@sunny.example']);
    expect(find.text('Check your email'), findsOneWidget);
    await save(tester);
    expect(auth.saved, [('thandi@sunny.example', '482915', 'a-new-password')]);
    expect(find.text('Your new password is saved'), findsOneWidget);
    expect(find.byKey(EmailResetSheet.signInKey), findsOneWidget);
    expect(find.byKey(EmailResetSheet.passwordKey), findsNothing);
  });

  testWidgets('waiting shows a shimmer and takes one tap', (tester) async {
    auth.wait = Completer<void>();
    await open(tester, const EmailResetSheet(initialEmail: 'thandi@sunny.example'));
    await tester.tap(find.byKey(EmailResetSheet.sendKey));
    await go(tester);
    expect(find.byType(Loading), findsOneWidget);
    await tester.tap(find.byKey(EmailResetSheet.sendKey), warnIfMissed: false);
    await go(tester);
    expect(auth.sent, hasLength(1));
    auth.wait!.complete();
    await go(tester);
    expect(find.byKey(EmailResetSheet.codeKey), findsOneWidget);
  });

  testWidgets('what is missing is said before anything is sent', (tester) async {
    await open(tester, const EmailResetSheet());
    await toCode(tester, email: 'thandi');
    expect(find.text("That doesn't look like an email address."), findsOneWidget);
    expect(auth.sent, isEmpty);
    await toCode(tester);
    await save(tester, code: '482');
    expect(find.text("That code didn't work. Check it, or send a new one."), findsOneWidget);
    await save(tester, password: 'seven77');
    expect(find.text('Your new password needs at least 8 characters.'), findsOneWidget);
    expect(auth.saved, isEmpty);
  });

  testWidgets('each refusal has its own words, and typing clears them', (tester) async {
    await open(tester, const EmailResetSheet());
    for (final (status, words) in [
      (429, 'Too many tries. Wait a few minutes, then try again.'),
      (500, 'Something went wrong on our side. Try again in a minute.'),
      (404, 'Something went wrong on our side. Try again in a minute.'),
    ]) {
      auth.sendFails = status;
      await toCode(tester);
      expect(find.text(words), findsOneWidget, reason: '$status');
      expect(find.byKey(EmailResetSheet.codeKey), findsNothing);
    }
    auth.sendFails = null;
    await toCode(tester);
    for (final (status, words) in [
      (400, "That code didn't work. Check it, or send a new one."),
      (429, 'Too many tries. Wait a few minutes, then try again.'),
      (500, 'Something went wrong on our side. Try again in a minute.'),
    ]) {
      auth.saveFails = status;
      await save(tester);
      expect(find.text(words), findsOneWidget, reason: '$status');
    }
    await tester.enterText(box(EmailResetSheet.codeKey), '11');
    await go(tester);
    expect(find.byKey(EmailResetSheet.problemKey), findsNothing);
  });

  testWidgets('no network says so and asks nothing', (tester) async {
    radio = ['none'];
    await open(tester, const EmailResetSheet());
    await toCode(tester);
    expect(find.byKey(EmailResetSheet.problemKey), findsOneWidget);
    expect(auth.sent, isEmpty);
  });

  testWidgets('a new code empties the box, and another email goes back', (tester) async {
    await open(tester, const EmailResetSheet());
    await toCode(tester);
    await tester.enterText(box(EmailResetSheet.codeKey), '111111');
    await go(tester);
    await tester.tap(find.byKey(EmailResetSheet.againKey));
    await go(tester);
    expect(auth.sent, hasLength(2));
    expect(find.text("We've sent a new code. Only the newest one works."), findsOneWidget);
    expect(tester.widget<TextField>(box(EmailResetSheet.codeKey)).controller?.text, isEmpty);
    await tester.tap(find.byKey(EmailResetSheet.otherEmailKey));
    await go(tester);
    expect(tester.widget<TextField>(box(EmailResetSheet.emailKey)).controller?.text, 'thandi@sunny.example');
  });

  // An app that signs in with email opened a reset sheet with no box to type
  // the email in.
  testWidgets('from the login sheet and back to it, with the email filled in', (tester) async {
    AuthEntryConfig.signUpType = SignUpType.email;
    await open(tester, const LoginScreen());
    await tester.enterText(find.byType(TextField).first, 'thandi@sunny.example');
    await tester.pump();
    await tester.tap(find.text('Forgot password'));
    await go(tester);
    expect(tester.widget<TextField>(box(EmailResetSheet.emailKey)).controller?.text, 'thandi@sunny.example');
    await tester.tap(find.byKey(EmailResetSheet.sendKey));
    await go(tester);
    await save(tester);
    await tester.tap(find.byKey(EmailResetSheet.signInKey));
    await go(tester);
    expect(find.byType(EmailResetSheet), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('thandi@sunny.example'), findsOneWidget);
    expect(user.loggedOut, 0);
  });

  testWidgets('changed from the profile: this device is signed out too', (tester) async {
    AuthEntryConfig.signUpType = SignUpType.email;
    await LocalStorage.setToken('t');
    await open(tester, const ResetPasswordPage());
    expect(find.byKey(EmailResetSheet.backKey), findsNothing);
    await toCode(tester);
    await save(tester);
    await tester.tap(find.byKey(EmailResetSheet.signInKey));
    await go(tester);
    expect(user.loggedOut, 1);
    expect(routes.login, 1);
  });

  testWidgets('a phone sign-in keeps its own field', (tester) async {
    await open(tester, const ResetPasswordPage());
    expect(find.byType(IntlPhoneField), findsOneWidget);
    expect(find.byType(EmailResetSheet), findsNothing);
  });

  testWidgets('email or phone: a typed email goes on to its code', (tester) async {
    AuthEntryConfig.signUpType = SignUpType.both;
    await open(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
              context: context, isScrollControlled: true, builder: (_) => const ResetPasswordPage()),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await go(tester);
    await tester.enterText(find.byType(TextField), 'thandi@sunny.example');
    await tester.tap(find.text('Send'));
    await go(tester);
    expect(auth.sent, ['thandi@sunny.example']);
    expect(find.byKey(EmailResetSheet.codeKey), findsOneWidget);
  });
}
