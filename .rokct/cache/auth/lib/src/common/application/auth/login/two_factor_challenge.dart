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

import 'package:base_sdk/src/handlers/handlers.dart';
import 'package:base_sdk/src/models/models.dart';

import 'package:auth_sdk/src/common/domain/interface/two_factor_login.dart';

/// The backend's answer to a right password for a user whose role needs a
/// two-factor code: no token yet, a challenge to finish (queue item 155).
class TwoFactorChallenge {
  /// Names the open challenge; sent back with the code.
  final String tmpId;

  /// The otpauth:// link for an authenticator app, sent only on the first
  /// sign-in, before the person has added the account to their app.
  final String? setupUri;

  const TwoFactorChallenge({required this.tmpId, this.setupUri});

  /// The challenge in a login reply (its `data`, or the reply itself), or
  /// null when the reply is a normal sign-in or no challenge at all.
  static TwoFactorChallenge? fromLoginReply(Object? reply) {
    if (reply is! Map) return null;
    final Object? inner = reply['data'];
    final Map<dynamic, dynamic> data = inner is Map ? inner : reply;
    final String token = (data['access_token'] ?? data['token'] ?? '').toString();
    final String tmpId = (data['tmp_id'] ?? '').toString().trim();
    if (token.isNotEmpty || tmpId.isEmpty) return null;
    final String setup = (data['otp_setup_uri'] ?? '').toString().trim();
    return TwoFactorChallenge(tmpId: tmpId, setupUri: setup.isEmpty ? null : setup);
  }
}

/// A login that stopped at the two-factor step. It carries no token, so
/// nothing may take it for a session; the login asks for the code first.
class TwoFactorLoginResponse extends LoginResponse {
  final TwoFactorChallenge challenge;
  TwoFactorLoginResponse(this.challenge, {String? message})
      : super(status: true, message: message);
}

/// Asks the person for the code; null when they close the sheet. [error]
/// is shown above the field when the last code was refused.
typedef AskTwoFactorCode = Future<String?> Function({String? setupUri, String? error});

/// The backend's word for a code that was simply wrong (core
/// TwoFactor.finish). Only then is the same challenge asked again: an
/// expired challenge or too many wrong codes ends the sign-in.
bool isWrongTwoFactorCode(String error, int status) =>
    status == 401 && error.toLowerCase().contains('incorrect verification code');

/// Runs the code step: asks, sends, and asks again with [wrongCodeText]
/// while the code is merely wrong. Returns the finished sign-in, the
/// refusal that ended it, or null when the person closed the sheet.
Future<ApiResult<LoginResponse>?> completeTwoFactor({
  required TwoFactorChallenge challenge,
  required TwoFactorLogin repository,
  required AskTwoFactorCode ask,
  required String wrongCodeText,
}) async {
  String? error;
  while (true) {
    final String? code = await ask(setupUri: challenge.setupUri, error: error);
    final String digits = (code ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    final ApiResult<LoginResponse> result =
        await repository.verifyLoginOtp(tmpId: challenge.tmpId, otp: digits);
    final bool again = result.maybeWhen(
      failure: (String e, int status) => isWrongTwoFactorCode(e, status),
      orElse: () => false,
    );
    if (!again) return result;
    error = wrongCodeText;
  }
}
