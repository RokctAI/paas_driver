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

// Signing in again after Log out, for an account that needs the code from an
// authenticator app (Ray 2026-12-26, seen in the Sticks app): the real login
// page shows "Welcome back", and the shared sign-in still opens the page for
// the code. Also what an app with its own sign-in client asks through,
// LoginPageOnScreen, follows whatever the login page shows.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart' show MockClient;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:auth_sdk/auth_sdk.dart' show LoginPageOnScreen, TwoFactorCodeSheet;
import 'package:auth_sdk/src/common/application/auth/login/two_factor_challenge.dart';
import 'package:auth_sdk/src/common/domain/interface/auth_session_policy.dart';
import 'package:auth_sdk/src/common/domain/interface/two_factor_login.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/login_page.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/login_screen.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/welcome_back_entry.dart';
import 'package:auth_sdk/src/common/services/entry_config.dart';
import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/domain/interface/auth.dart';
import 'package:base_sdk/src/domain/interface/settings.dart';
import 'package:base_sdk/src/domain/interface/user.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/models/models.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/services/app_connectivity.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/remembered_account.dart';

const _home = ValueKey('signed in');
const _own = ValueKey("the app's own login page");

class _Auth extends Fake implements AuthRepositoryFacade, TwoFactorLogin {
  final codes = <(String, String)>[];

  @override
  Future<ApiResult<LoginResponse>> login({required String email, required String password}) async =>
      ApiResult.success(data: TwoFactorLoginResponse(const TwoFactorChallenge(tmpId: 't1')));

  @override
  Future<ApiResult<LoginResponse>> verifyLoginOtp({required String tmpId, required String otp}) async {
    codes.add((tmpId, otp));
    return ApiResult.success(
      data: LoginResponse(status: true, data: UserData(accessToken: 'tok', user: UserModel(email: 'thandi@example.co.za'))),
    );
  }
}

class _User extends Fake implements UserRepositoryFacade {}

class _Settings extends Fake implements SettingsRepositoryFacade {
  @override
  Future<ApiResult<LanguagesResponse>> getLanguages() async => const ApiResult.failure(error: 'none', statusCode: 503);
}

class _Lands extends AuthSessionPolicy {
  const _Lands();
  @override
  void onAuthenticated(BuildContext context, {String? role}) => Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(key: _home)), (_) => false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;

  setUp(() async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('sms_autofill'), (_) async => null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'), (call) async => call.method == 'check' ? ['wifi'] : null);
    AppConnectivity.testClient = MockClient((_) async => http.Response('', 503));
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await RememberedAccount.remember(ProfileData(firstname: 'Thandi', email: 'thandi@example.co.za'));
    auth = _Auth();
    getIt
      ..registerSingleton<AuthRepositoryFacade>(auth)
      ..registerSingleton<UserRepositoryFacade>(_User())
      ..registerSingleton<SettingsRepositoryFacade>(_Settings());
    AuthSessionPolicy.I = const _Lands();
    AuthEntryConfig.signUpType = SignUpType.email;
    AuthEntryConfig.pageBuilder = (_, __) => const SizedBox.expand(key: _own);
  });

  tearDown(() async {
    AuthEntryConfig.reset();
    AuthSessionPolicy.I = const AuthSessionPolicy();
    AppConnectivity.testClient = null;
    await getIt.reset();
  });

  /// The test font draws each letter as a wide square, so some words run wide
  /// only here.
  Future<void> go(WidgetTester t, Future<void> Function() act) async {
    final onError = FlutterError.onError;
    FlutterError.onError = (d) => d.exceptionAsString().contains('overflowed') ? null : onError?.call(d);
    try {
      await act();
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    } finally {
      FlutterError.onError = onError;
    }
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await go(
      t,
      () => t.pumpWidget(ProviderScope(
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, __) => MaterialApp(theme: ThemeData(useMaterial3: false), home: const LoginPage()),
        ),
      )),
    );
    expect(find.byType(WelcomeBackEntry), findsOneWidget);
    expect(find.byKey(_own), findsNothing);
  }

  testWidgets('from "Welcome back" the shared sign-in opens the page for the code', (t) async {
    await open(t);
    await go(t, () => t.tap(find.byKey(WelcomeBackEntry.accountKey)));
    final fields = find.descendant(of: find.byType(LoginScreen), matching: find.byType(TextField));
    await go(t, () => t.enterText(fields.at(1), 'the-password'));
    await go(t, () => t.tap(find.descendant(of: find.byType(LoginScreen), matching: find.byType(CustomButton)).first));
    expect(find.byType(TwoFactorCodeSheet), findsOneWidget);
    expect(LocalStorage.getToken(), isEmpty, reason: 'no code yet');
    await go(
        t,
        () => t.enterText(
            find.descendant(of: find.byKey(TwoFactorCodeSheet.codeKey), matching: find.byType(TextField)), '123456'));
    expect(auth.codes, [('t1', '123456')]);
    expect(find.byKey(_home), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('LoginPageOnScreen asks over whatever the login page shows, and nowhere without one', (t) async {
    Future<String?> ask() => LoginPageOnScreen.askCode(noPage: () => throw StateError('no login page'));
    expect(ask, throwsStateError);
    await open(t);
    late Future<String?> first;
    await go(t, () async {
      first = ask();
    });
    expect(find.byType(TwoFactorCodeSheet), findsOneWidget);
    await go(
        t,
        () => t.enterText(
            find.descendant(of: find.byKey(TwoFactorCodeSheet.codeKey), matching: find.byType(TextField)), '654321'));
    expect(await first, '654321');
    await go(t, () => t.tap(find.byKey(WelcomeBackEntry.anotherKey)));
    expect(find.byKey(_own), findsOneWidget);
    late Future<String?> second;
    await go(t, () async {
      second = ask();
    });
    expect(find.byType(TwoFactorCodeSheet), findsOneWidget);
    await go(t, () async => Navigator.of(t.element(find.byType(TwoFactorCodeSheet))).pop());
    expect(await second, isNull);
    await t.pumpWidget(const SizedBox.shrink());
    expect(LoginPageOnScreen.context, isNull);
  });
}
