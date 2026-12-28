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

// api_response answers HTTP 200 with the real outcome in the body's
// status_code. A wrong password (401), an unverified account (403) and a
// wrong or expired reset code (400) used to be taken as success: login
// saved an empty token, reset went on to the new-password step. The real
// gateway runs here against a recording adapter that answers like the
// backend does.

// compliance-ignore-file: flutter-http-timeout (test or caller of base_sdk's shared HttpService (timeouts set there); no Dio client is built here without timeouts)

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/handlers/http_service.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';
import 'package:base_sdk/src/models/models.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/domain/interface/sign_up_carry_on.dart';
import 'package:auth_sdk/src/common/infrastructure/repositories/auth_repository.dart';

class _BodyAdapter implements HttpClientAdapter {
  _BodyAdapter(this.body);

  final Map<String, dynamic> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      // The stub Dio carries no FrappeResponseInterceptor, so the body is
      // served already unwrapped, as the gateway hands it on.
      jsonEncode(body),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _StubHttpService extends HttpService {
  _StubHttpService(this.adapter);

  final _BodyAdapter adapter;

  @override
  Dio client({bool requireAuth = false, bool routing = false}) =>
      Dio()..httpClientAdapter = adapter;
}

Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> answer(Map<String, dynamic> body) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    if (getIt.isRegistered<HttpService>()) {
      await getIt.unregister<HttpService>();
    }
    getIt.registerSingleton<HttpService>(_StubHttpService(_BodyAdapter(body)));
  }

  tearDown(() async {
    if (getIt.isRegistered<HttpService>()) {
      await getIt.unregister<HttpService>();
    }
  });

  test('a wrong password is a failure carrying the backend message', () async {
    await answer(<String, dynamic>{
      'message': 'Invalid credentials',
      'status_code': 401,
    });
    final result = await AuthRepository().login(email: 'a@b.c', password: 'x');
    result.when(
      success: (_) => fail('a 401 body must not be a successful login'),
      failure: (error, status) {
        expect(error, 'Invalid credentials');
        expect(status, 401);
      },
    );
  });

  group('carrying on a sign-up (queue item 342)', () {
    Future<ApiResult<VerifyData>> carryOn() => AuthRepository().carryOnSignUp(email: 'a@b.c', password: 'x');

    test('an email that is proven goes on, with its token', () async {
      await answer(<String, dynamic>{
        'message': 'Logged In',
        'status_code': 200,
        'data': {'access_token': 't-1', 'user': {'id': 'a@b.c', 'email': 'a@b.c'}},
      });
      (await carryOn()).when(
        success: (data) {
          expect(data, isA<CarriedOnSignUp>());
          expect(data.token, 't-1');
          expect(data.user?.email, 'a@b.c');
        },
        failure: (error, status) => fail('$status $error'),
      );
    });

    test('an email never proven asks for its code, with no token', () async {
      await answer(<String, dynamic>{
        'message': 'Account not verified.',
        'status_code': 403,
        'data': {'verification_required': true, 'email': 'a@b.c'},
      });
      (await carryOn()).when(
        success: (data) {
          expect(data, isNot(isA<CarriedOnSignUp>()));
          expect(data.token, isNull);
        },
        failure: (error, status) => fail('$status $error'),
      );
    });

    for (final body in <Map<String, dynamic>>[
      {'message': 'Invalid login credentials', 'status_code': 401},
      {'message': 'User disabled or missing', 'status_code': 403},
      {'message': 'Two-factor code required', 'status_code': 200, 'data': {'tmp_id': 'tmp-1'}},
    ]) {
      test('"${body['message']}" carries nothing on', () async {
        await answer(body);
        expect(await carryOn(), isA<Failure<dynamic>>());
      });
    }
  });

  test('an unverified account (403) is a failure', () async {
    await answer(<String, dynamic>{
      'message': 'Please verify your email',
      'status_code': 403,
    });
    final result = await AuthRepository().login(email: 'a@b.c', password: 'x');
    expect(result, isA<Failure<dynamic>>());
  });

  test('a wrong or expired reset code is a failure', () async {
    await answer(<String, dynamic>{
      'message': 'Invalid or expired verification code',
      'status_code': 400,
    });
    final result = await AuthRepository().resetPasswordWithCode(
      email: 'a@b.c',
      verifyCode: '000000',
      password: 'a-new-password',
    );
    result.when(
      success: (_) => fail('a 400 body must not confirm the reset'),
      failure: (error, status) => expect(status, 400),
    );
  });

  test('too many reset codes asked for (429) is a failure', () async {
    await answer(<String, dynamic>{
      'message': 'Too many attempts. Please try again later.',
      'status_code': 429,
    });
    final result = await AuthRepository().forgotPassword(email: 'a@b.c');
    result.when(
      success: (_) => fail('no code was sent'),
      failure: (error, status) => expect(status, 429),
    );
  });

  // The sign-up went on to "type the code we emailed" for an email that
  // already had an account: no code was ever sent (queue item 267).
  test('an email that already has an account (409) fails the sign-up', () async {
    await answer(<String, dynamic>{
      'message': 'Email address already registered.',
      'status_code': 409,
    });
    for (final result in [
      await AuthRepository().sigUpWithData(user: UserModel(email: 'a@b.c', password: 'x')),
      await AuthRepository().sigUpWithPhone(user: UserModel(phone: '+27', password: 'x')),
    ]) {
      result.when(
        success: (_) => fail('a 409 body must not be a sign-up'),
        failure: (error, status) {
          expect(error, 'Email address already registered.');
          expect(status, 409);
        },
      );
    }
  });

  test('a sign-up that worked still succeeds, with no token yet', () async {
    await answer(<String, dynamic>{
      'message': 'User registered successfully.',
      'status_code': 200,
      'data': {'user': {'id': 'a@b.c', 'email': 'a@b.c'}},
    });
    final result = await AuthRepository().sigUpWithData(user: UserModel(email: 'a@b.c', password: 'x'));
    result.when(
      success: (data) {
        expect(data.token, isNull);
        expect(data.user?.email, 'a@b.c');
      },
      failure: (error, status) => fail('$status $error'),
    );
  });

  test('a home SDK can sign people up at another address', () async {
    final gateway = _OtherAddress();
    final result = await AuthRepository(gateway: gateway).verifyEmailCode(email: 'a@b.c', verifyCode: '123456');
    expect(gateway.cmds, ['api.user.verify_email_code']);
    result.when(success: (r) => expect(r.data?.token, 't1'), failure: (e, s) => fail('$s $e'));
  });
}

class _OtherAddress extends PlatformGateway {
  final List<String> cmds = [];

  @override
  Future<dynamic> call(
    String cmd, {
    Map<String, dynamic>? payload,
    bool requireAuth = true,
    Options? options,
    String? baseUrl,
  }) async {
    cmds.add(cmd);
    return {'status_code': 200, 'data': {'token': 't1'}};
  }
}
