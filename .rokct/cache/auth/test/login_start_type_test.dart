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

// Ray 2026-12-19: "Since app decide what it wants in auth, let apps decide
// which login is default. For sticks let email login the default". The
// login sheet starts on the app's choice; an app that sets nothing keeps
// the build's SIGN_UP_TYPE (phone when unset).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/domain/interface/auth.dart';
import 'package:base_sdk/src/domain/interface/settings.dart';
import 'package:base_sdk/src/domain/interface/user.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/login/login_screen.dart';
import 'package:auth_sdk/src/common/services/entry_config.dart';

// Drawing the sheet must not sign anyone in.
class _UnusedAuth implements AuthRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('AuthRepositoryFacade.${i.memberName}');
}

class _UnusedUser implements UserRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('UserRepositoryFacade.${i.memberName}');
}

class _UnusedSettings implements SettingsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('SettingsRepositoryFacade.${i.memberName}');
}

Widget _host() => ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => const MaterialApp(home: Scaffold(body: LoginScreen())),
      ),
    );

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    if (!getIt.isRegistered<AuthRepositoryFacade>()) getIt.registerSingleton<AuthRepositoryFacade>(_UnusedAuth());
    if (!getIt.isRegistered<SettingsRepositoryFacade>()) getIt.registerSingleton<SettingsRepositoryFacade>(_UnusedSettings());
    if (!getIt.isRegistered<UserRepositoryFacade>()) getIt.registerSingleton<UserRepositoryFacade>(_UnusedUser());
  });
  tearDown(AuthEntryConfig.reset);

  test('an app that sets nothing starts on the build\'s way (phone when unset)', () {
    AuthEntryConfig.reset();
    expect(AuthEntryConfig.signUpType, isNull);
    expect(AuthEntryConfig.startSignUpType, SignUpType.phone);
  });

  test('the app\'s choice wins', () {
    AuthEntryConfig.signUpType = SignUpType.email;
    expect(AuthEntryConfig.startSignUpType, SignUpType.email);
  });

  testWidgets('the login sheet opens on phone by default', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host());
    await tester.pump();
    expect(find.byType(IntlPhoneField), findsOneWidget);
  });

  testWidgets('an app set to email opens the login sheet on email', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    AuthEntryConfig.signUpType = SignUpType.email;
    await tester.pumpWidget(_host());
    await tester.pump();
    expect(find.byType(IntlPhoneField), findsNothing);
  });
}
