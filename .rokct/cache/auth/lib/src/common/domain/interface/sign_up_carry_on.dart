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

/// auth_sdk-local capability (queue item 342): Register was filled in with an
/// email that already has an account. When the password is that account's,
/// the person made it themselves and stopped halfway, so they go on instead
/// of being told that the email is taken.
///
/// Kept out of base_sdk's `AuthRepositoryFacade` the same way as
/// `EmailCodeVerification`.
abstract class SignUpCarryOn {
  /// - the email was proven before: a [CarriedOnSignUp];
  /// - it never was: a new code is sent, and the answer is a [VerifyData]
  ///   without a token, as after a new sign-up;
  /// - anything else (another password, a switched-off account, an account
  ///   that signs in with a second code): a failure.
  Future<ApiResult<VerifyData>> carryOnSignUp({
    required String email,
    required String password,
  });
}

/// A sign-up that goes on where it stopped, with the email proven already:
/// Register asks for no code. The token may be left out, when the home SDK
/// keeps it for its own next step.
class CarriedOnSignUp extends VerifyData {
  CarriedOnSignUp({super.token, super.user});
}
