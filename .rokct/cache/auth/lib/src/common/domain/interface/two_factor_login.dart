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

/// auth_sdk-local capability: finish a sign-in that asked for a two-factor
/// code (queue item 155).
///
/// For a user whose role needs it, the backend answers the password step
/// with a challenge instead of a token (core pulsar/two_factor_login.py:
/// tmp_id, and otp_setup_uri on the first sign-in). The code from the
/// person's authenticator app finishes it through
/// `api.user.verify_login_otp`, which answers like a normal sign-in.
/// base_sdk's [AuthRepositoryFacade] is core-owned, so callers downcast
/// with `is TwoFactorLogin`, the same way as [GoogleIdTokenSignIn].
abstract class TwoFactorLogin {
  Future<ApiResult<LoginResponse>> verifyLoginOtp({
    required String tmpId,
    required String otp,
  });
}
