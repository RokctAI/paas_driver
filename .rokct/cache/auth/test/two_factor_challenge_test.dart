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

// The two-factor step at sign-in (queue item 155): reading the challenge out
// of a login reply, and the ask-send-ask-again loop the login runs.

import 'package:flutter_test/flutter_test.dart';

import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/models/models.dart';

import 'package:auth_sdk/src/common/application/auth/login/two_factor_challenge.dart';
import 'package:auth_sdk/src/common/domain/interface/two_factor_login.dart';

class _Repo implements TwoFactorLogin {
  _Repo(this.answers);
  final List<ApiResult<LoginResponse>> answers;
  final List<(String, String)> sent = [];

  @override
  Future<ApiResult<LoginResponse>> verifyLoginOtp({required String tmpId, required String otp}) async {
    sent.add((tmpId, otp));
    return answers.removeAt(0);
  }
}

ApiResult<LoginResponse> _signedIn() =>
    ApiResult.success(data: LoginResponse(status: true, data: UserData(accessToken: 'tok')));

void main() {
  group('TwoFactorChallenge.fromLoginReply', () {
    test('reads the challenge from the reply data, with the set-up link', () {
      final c = TwoFactorChallenge.fromLoginReply({
        'message': 'Two-factor code required',
        'data': {
          'two_factor_required': true,
          'tmp_id': 'abc',
          'method': 'OTP App',
          'setup': false,
          'otp_setup_uri': 'otpauth://totp/Pulsar:a%40b.c?secret=X',
        },
        'status_code': 200,
      });
      expect(c, isNotNull);
      expect(c!.tmpId, 'abc');
      expect(c.setupUri, 'otpauth://totp/Pulsar:a%40b.c?secret=X');
    });

    test('a later sign-in has no set-up link', () {
      final c = TwoFactorChallenge.fromLoginReply({'data': {'tmp_id': 'abc', 'setup': true}});
      expect(c!.setupUri, isNull);
    });

    test('a reply at the top level is read too (the Pulsar login method)', () {
      expect(TwoFactorChallenge.fromLoginReply({'tmp_id': 'abc'})!.tmpId, 'abc');
    });

    test('a normal sign-in is no challenge', () {
      expect(TwoFactorChallenge.fromLoginReply({'data': {'access_token': 't', 'user': {}}}), isNull);
      expect(TwoFactorChallenge.fromLoginReply({'data': {'tmp_id': 'abc', 'access_token': 't'}}), isNull);
      expect(TwoFactorChallenge.fromLoginReply({'data': {}}), isNull);
      expect(TwoFactorChallenge.fromLoginReply(null), isNull);
    });
  });

  group('isWrongTwoFactorCode', () {
    test('only a plainly wrong code asks again', () {
      expect(isWrongTwoFactorCode('Incorrect verification code', 401), isTrue);
      expect(isWrongTwoFactorCode('Login session expired, log in again', 401), isFalse);
      expect(isWrongTwoFactorCode('Too many wrong codes, log in again', 401), isFalse);
      expect(isWrongTwoFactorCode('Too many wrong codes, try again later', 429), isFalse);
    });
  });

  group('completeTwoFactor', () {
    const challenge = TwoFactorChallenge(tmpId: 'abc', setupUri: 'otpauth://x');

    test('sends the code with the challenge and returns the sign-in', () async {
      final repo = _Repo([_signedIn()]);
      final asks = <(String?, String?)>[];
      final r = await completeTwoFactor(
        challenge: challenge,
        repository: repo,
        ask: ({String? setupUri, String? error}) async {
          asks.add((setupUri, error));
          return '123 456';
        },
        wrongCodeText: 'wrong',
      );
      expect(r, isA<Success<LoginResponse>>());
      expect(repo.sent, [('abc', '123456')]);
      expect(asks, [('otpauth://x', null)]);
    });

    test('a wrong code asks again on the same challenge, with the error line', () async {
      final repo = _Repo([
        const ApiResult.failure(error: 'Incorrect verification code', statusCode: 401),
        _signedIn(),
      ]);
      final asks = <String?>[];
      final r = await completeTwoFactor(
        challenge: challenge,
        repository: repo,
        ask: ({String? setupUri, String? error}) async {
          asks.add(error);
          return asks.length == 1 ? '111111' : '222222';
        },
        wrongCodeText: 'wrong',
      );
      expect(r, isA<Success<LoginResponse>>());
      expect(asks, [null, 'wrong']);
      expect(repo.sent, [('abc', '111111'), ('abc', '222222')]);
    });

    test('an expired challenge ends the step with its refusal', () async {
      final repo = _Repo([
        const ApiResult.failure(error: 'Login session expired, log in again', statusCode: 401),
      ]);
      var asked = 0;
      final r = await completeTwoFactor(
        challenge: challenge,
        repository: repo,
        ask: ({String? setupUri, String? error}) async {
          asked++;
          return '111111';
        },
        wrongCodeText: 'wrong',
      );
      expect(asked, 1);
      r!.when(
        success: (_) => fail('an expired challenge is no sign-in'),
        failure: (e, s) => expect(e, 'Login session expired, log in again'),
      );
    });

    test('closing the sheet sends nothing', () async {
      final repo = _Repo([]);
      final r = await completeTwoFactor(
        challenge: challenge,
        repository: repo,
        ask: ({String? setupUri, String? error}) async => null,
        wrongCodeText: 'wrong',
      );
      expect(r, isNull);
      expect(repo.sent, isEmpty);
    });
  });
}
