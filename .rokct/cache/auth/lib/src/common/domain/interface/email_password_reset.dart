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

/// auth_sdk-local capability: save a new password with the 6-digit code that
/// `forgotPassword` mailed (`api.user.forgot_password_confirm` with the
/// password in it, the same call the website makes). It signs nobody in: the
/// server ends every sign-in of that person, and the two-factor code is still
/// asked at the next one.
///
/// Kept out of base_sdk's [AuthRepositoryFacade] (core-owned, fixed) the same
/// way as [EmailCodeVerification].
abstract class EmailPasswordReset {
  Future<ApiResult<void>> resetPasswordWithCode({
    required String email,
    required String verifyCode,
    required String password,
  });
}
