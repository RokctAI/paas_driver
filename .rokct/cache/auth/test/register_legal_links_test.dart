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

// Agent queue item 1099: the register form's Terms and Privacy policy lead
// somewhere in every app, and the server hears which texts they were.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/domain/interface/auth.dart';
import 'package:base_sdk/src/domain/interface/settings.dart';
import 'package:base_sdk/src/domain/interface/user.dart';
import 'package:base_sdk/src/navigation/embedded_widgets.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/presentation/pages/auth/register/register_page.dart';
import 'package:auth_sdk/src/common/services/registration_config.dart';

/// An app that has none of the other SDKs' pages, as the composer writes it.
class _NoPages implements EmbeddedWidgets {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('not composed: ${i.memberName}');
}

/// An app with corporate_sdk.
class _Pages extends _NoPages {
  @override
  Widget termPage() => const Material(child: Text('the terms page'));
  @override
  Widget policyPage() => const Material(child: Text('the policy page'));
}

class _Auth implements AuthRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('${i.memberName}');
}

class _User implements UserRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('${i.memberName}');
}

class _Settings implements SettingsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('${i.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    getIt
      ..registerSingleton<AuthRepositoryFacade>(_Auth())
      ..registerSingleton<UserRepositoryFacade>(_User())
      ..registerSingleton<SettingsRepositoryFacade>(_Settings());
    EmbeddedWidgets.I = _NoPages();
  });
  tearDown(() async {
    AuthLegalTexts.reset();
    RegistrationTerms.termsAccepted = false;
    RegistrationTerms.version = null;
    await getIt.reset();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, __) => const MaterialApp(home: Scaffold(body: RegisterPage(isOnlyEmail: true))),
      ),
    ));
    await tester.pump();
  }

  bool underlined(WidgetTester tester, String words) =>
      tester.widget<Text>(find.text(words)).style?.decoration == TextDecoration.underline;

  testWidgets('an app\'s own texts open from both links', (tester) async {
    final opened = <String>[];
    AuthLegalTexts.openTerms = () => opened.add('terms');
    AuthLegalTexts.openPrivacy = () => opened.add('privacy');
    await open(tester);
    await tester.tap(find.text('Terms'));
    await tester.tap(find.text('Privacy policy'));
    expect(opened, ['terms', 'privacy']);
  });

  testWidgets('an app with corporate_sdk keeps its pages', (tester) async {
    EmbeddedWidgets.I = _Pages();
    await open(tester);
    expect(underlined(tester, 'Terms'), isTrue);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('the policy page'), findsOneWidget);
  });

  testWidgets('with nothing behind them the names are plain words, and a tap does no harm', (tester) async {
    await open(tester);
    expect(underlined(tester, 'Terms'), isFalse);
    expect(underlined(tester, 'Privacy policy'), isFalse);
    await tester.tap(find.text('Terms'), warnIfMissed: false);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the texts of that moment go along with the yes', (tester) async {
    AuthLegalTexts.versions = () async => 'privacy 2026-12-26, terms 2026-12-26';
    await open(tester);
    expect(RegistrationTerms.signUpExtras(), isEmpty); // no yes yet
    RegistrationTerms.termsAccepted = true;
    expect(RegistrationTerms.signUpExtras(), {'terms_accepted': 1, 'terms_version': 'privacy 2026-12-26, terms 2026-12-26'});
  });

  testWidgets('texts that can\'t be read are left out, and Register goes on', (tester) async {
    RegistrationTerms.version = 'terms 2025-01-01';
    AuthLegalTexts.versions = () async => throw Exception('no connection');
    await open(tester);
    RegistrationTerms.termsAccepted = true;
    expect(RegistrationTerms.signUpExtras(), {'terms_accepted': 1});
    expect(tester.takeException(), isNull);
  });
}
