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

// Queue item 476: signing up is by email in every app. The server can't text a
// code, so a sign-up with only a phone number ended in an account nobody could
// open. Signing in with a phone number and a password stays.

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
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
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/presentation/components/buttons/social_button.dart';
import 'package:base_sdk/src/services/bundled_translations.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/domain/interface/sign_up_carry_on.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/confirmation/register_confirmation_page.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/login_screen.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/register/register_page.dart';
import 'package:auth_sdk/src/common/services/entry_config.dart';
import 'package:auth_sdk/src/translations/auth_en_translations.dart';

class _Auth implements AuthRepositoryFacade {
  final signedUp = <UserModel>[];
  VerifyData answer = VerifyData();

  @override
  Future<ApiResult<VerifyData>> sigUpWithData({required UserModel user, String? idempotencyKey}) async {
    signedUp.add(user);
    return ApiResult.success(data: answer);
  }

  // sendOtp and sigUpWithPhone land here: nobody signs up by phone.
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('AuthRepositoryFacade.${i.memberName}');
}

class _Router extends Fake implements StackRouter {
  final replaced = <String>[];

  @override
  Future<T?> replaceNamed<T extends Object?>(String path, {bool includePrefixMatches = false, OnNavigationFailure? onFailure}) async {
    replaced.add(path);
    return null;
  }
}

class _User implements UserRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('UserRepositoryFacade.${i.memberName}');
}

class _Settings implements SettingsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('SettingsRepositoryFacade.${i.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late _Router router;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    BundledTranslations.register('en', kAuthEnTranslations);
    auth = _Auth();
    router = _Router();
    getIt
      ..registerSingleton<AuthRepositoryFacade>(auth)
      ..registerSingleton<UserRepositoryFacade>(_User())
      ..registerSingleton<SettingsRepositoryFacade>(_Settings());
    // The details step then talks to the server only, with no local account.
    AuthEntryConfig.offlineSignUp = false;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('sms_autofill'), (_) async => null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'), (call) async => call.method == 'check' ? ['wifi'] : null);
  });
  tearDown(() async {
    AuthEntryConfig.reset();
    AuthEntryConfig.offlineSignUp = true;
    await getIt.reset();
  });

  Future<void> go(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, Widget sheet) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The test font draws every letter as a wide square, so words run wide only here.
    final onError = FlutterError.onError;
    FlutterError.onError = (d) => d.exceptionAsString().contains('overflowed') ? null : onError?.call(d);
    addTearDown(() => FlutterError.onError = onError);
    await tester.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => MaterialApp(
          builder: (_, child) => StackRouterScope(controller: router, stateHash: 0, child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppSheet<void>(context, (_) => sheet, scroll: false),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await go(tester);
    FlutterError.onError = onError;
  }

  for (final way in [null, ...SignUpType.values]) {
    testWidgets('the sign-up sheet asks an email, whichever way sign-in starts ($way)', (tester) async {
      AuthEntryConfig.signUpType = way;
      await open(tester, const RegisterPage(isOnlyEmail: true));
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.byType(IntlPhoneField), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.widgetWithText(SocialButton, 'Phone'), findsNothing);
    });
  }

  testWidgets('a phone number is no email, and an email goes on to its code', (tester) async {
    await open(tester, const RegisterPage(isOnlyEmail: true));
    final button = find.text('Register').last;
    await tester.enterText(find.byType(TextField), '+27820000000');
    await tester.tap(button);
    await go(tester);
    expect(find.byType(TextField), findsOneWidget); // still there, and nothing was asked of the server
    expect(find.text('Email is not valid'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'thandi@sunny.example');
    await tester.tap(button);
    await go(tester);
    final boxes = find.byType(TextField); // phone, first name, surname, password twice, referral
    expect(boxes, findsNWidgets(6));
    await tester.enterText(boxes.at(0), '+27820000000');
    await tester.enterText(boxes.at(1), 'Thandi');
    await tester.enterText(boxes.at(3), 'a-new-password');
    await tester.enterText(boxes.at(4), 'a-new-password');
    await tester.ensureVisible(find.text('Register').last);
    await tester.tap(find.text('Register').last);
    await go(tester);
    expect(auth.signedUp.single.email, 'thandi@sunny.example');
    expect(auth.signedUp.single.phone, '+27820000000');
    expect(find.byType(RegisterConfirmationPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // ends the code sheet's timer
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a sign-up that stopped halfway goes on to the next steps, with no code to type', (tester) async {
    // The home SDK keeps the token for its own next step, as Sticks does.
    auth.answer = CarriedOnSignUp(user: ProfileData(email: 'thandi@sunny.example'));
    await open(tester, const RegisterPage(isOnlyEmail: true));
    await tester.enterText(find.byType(TextField), 'thandi@sunny.example');
    await tester.tap(find.text('Register').last);
    await go(tester);
    final boxes = find.byType(TextField);
    await tester.enterText(boxes.at(1), 'Thandi');
    await tester.enterText(boxes.at(3), 'her-first-password');
    await tester.enterText(boxes.at(4), 'her-first-password');
    await tester.ensureVisible(find.text('Register').last);
    await tester.tap(find.text('Register').last);
    await go(tester);
    expect(find.byType(RegisterConfirmationPage), findsNothing);
    expect(router.replaced, ['/registration-steps']);
    expect(LocalStorage.getToken(), isEmpty);
  });

  testWidgets('no empty "or" line where Google can\'t sign in', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await open(tester, const RegisterPage(isOnlyEmail: true));
      expect(find.byType(Divider), findsNothing);
      expect(find.byType(SocialButton), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('signing in with a phone number stays', (tester) async {
    await open(tester, const LoginScreen());
    expect(find.byType(IntlPhoneField), findsOneWidget);
  });
}
