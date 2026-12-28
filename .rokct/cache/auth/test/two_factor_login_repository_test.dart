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

// The two-factor calls on the real gateway (queue item 155), against a
// recording adapter that answers like core's api.user.login and
// api.user.verify_login_otp do.

// compliance-ignore-file: flutter-http-timeout (test or caller of base_sdk's shared HttpService (timeouts set there); no Dio client is built here without timeouts)

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/handlers/http_service.dart';
import 'package:base_sdk/src/services/local_storage.dart';

import 'package:auth_sdk/src/common/application/auth/login/two_factor_challenge.dart';
import 'package:auth_sdk/src/common/infrastructure/repositories/auth_repository.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);
  final Map<String, dynamic> body;
  final List<Object?> sent = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    sent.add(options.data);
    return ResponseBody.fromString(jsonEncode(body), 200,
        headers: <String, List<String>>{Headers.contentTypeHeader: <String>[Headers.jsonContentType]});
  }

  @override
  void close({bool force = false}) {}
}

class _Http extends HttpService {
  _Http(this.adapter);
  final _Adapter adapter;
  @override
  Dio client({bool requireAuth = false, bool routing = false}) => Dio()..httpClientAdapter = adapter;
}

Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<_Adapter> answer(Map<String, dynamic> body) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
    if (getIt.isRegistered<HttpService>()) await getIt.unregister<HttpService>();
    final a = _Adapter(body);
    getIt.registerSingleton<HttpService>(_Http(a));
    return a;
  }

  tearDown(() async {
    if (getIt.isRegistered<HttpService>()) await getIt.unregister<HttpService>();
  });

  test('a challenge from the password step is a two-factor login, not a session', () async {
    await answer(<String, dynamic>{
      'message': 'Two-factor code required',
      'data': {'two_factor_required': true, 'tmp_id': 'abc', 'otp_setup_uri': 'otpauth://totp/x'},
      'status_code': 200,
    });
    final r = await AuthRepository().login(email: 'a@b.c', password: 'x');
    r.when(
      success: (data) {
        expect(data, isA<TwoFactorLoginResponse>());
        final c = (data as TwoFactorLoginResponse).challenge;
        expect(c.tmpId, 'abc');
        expect(c.setupUri, 'otpauth://totp/x');
        expect(data.data?.accessToken, isNull);
      },
      failure: (e, s) => fail('a challenge is not a refusal: $e'),
    );
  });

  test('a normal sign-in is unchanged', () async {
    await answer(<String, dynamic>{
      'message': 'Logged In',
      'data': {'access_token': 'tok', 'user': {'id': 1, 'email': 'a@b.c'}},
      'status_code': 200,
    });
    final r = await AuthRepository().login(email: 'a@b.c', password: 'x');
    r.when(
      success: (data) {
        expect(data, isNot(isA<TwoFactorLoginResponse>()));
        expect(data.data?.accessToken, 'tok');
      },
      failure: (e, s) => fail(e),
    );
  });

  test('the code goes to verify_login_otp with the challenge and signs in', () async {
    final a = await answer(<String, dynamic>{
      'message': 'Logged In',
      'data': {'access_token': 'tok', 'refresh_token': 'ref', 'user': {'id': 1}},
      'status_code': 200,
    });
    final r = await AuthRepository().verifyLoginOtp(tmpId: 'abc', otp: '123456');
    r.when(success: (data) => expect(data.data?.accessToken, 'tok'), failure: (e, s) => fail(e));
    final body = a.sent.single;
    final sent = body is String ? jsonDecode(body) : body;
    expect(jsonEncode(sent), contains('api.user.verify_login_otp'));
    expect(jsonEncode(sent), contains('"tmp_id":"abc"'));
    expect(jsonEncode(sent), contains('"otp":"123456"'));
  });

  test('a wrong code is a failure carrying the backend message', () async {
    await answer(<String, dynamic>{'message': 'Incorrect verification code', 'status_code': 401});
    final r = await AuthRepository().verifyLoginOtp(tmpId: 'abc', otp: '000000');
    r.when(
      success: (_) => fail('a wrong code is no sign-in'),
      failure: (e, s) {
        expect(e, 'Incorrect verification code');
        expect(s, 401);
        expect(isWrongTwoFactorCode(e, s), isTrue);
      },
    );
  });
}
