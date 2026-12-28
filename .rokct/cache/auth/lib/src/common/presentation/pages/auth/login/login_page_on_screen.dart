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

// Why fixed (fixed by Claude Duet, 2026-12-26): the Sticks app asked for the
// two-factor code with the context of the first thing its login page drew.
// After Log out "Welcome back" takes that thing's place, so the code sheet had
// nowhere to open and the person read "Sign-in needs the code from your
// authenticator app" with no place to type it.

import 'package:flutter/widgets.dart';

import 'package:auth_sdk/src/common/presentation/pages/auth/login/two_factor_code_sheet.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';

/// The login page that is on the screen now, whatever it shows: the app's own
/// page, "Welcome back" or the intro. An app with its own sign-in client opens
/// the two-factor code sheet over it with [askCode]. Never keep a context from
/// `AuthEntryConfig.pageBuilder` for that: the login page draws other things in
/// the same place.
abstract final class LoginPageOnScreen {
  static final List<State> _pages = [];

  /// LoginPage says when it opens and closes. The newest one counts: while
  /// one login page takes the place of another both are there for a moment.
  static void opened(State page) => _pages.add(page);
  static void closed(State page) => _pages.remove(page);

  static BuildContext? get context {
    for (final page in _pages.reversed) {
      if (page.mounted) return page.context;
    }
    return null;
  }

  /// Opens the two-factor code sheet over the login page, in the app's own
  /// [look] when it has one. Null when the person closes it. [noPage] runs
  /// when no login page is on the screen, so that never passes for a person
  /// who closed the sheet.
  static Future<String?> askCode({
    String? setupUri,
    String? error,
    AppSheetLook Function(BuildContext context)? look,
    required Never Function() noPage,
  }) {
    final BuildContext? over = context;
    if (over == null) noPage();
    return askTwoFactorCode(over, setupUri: setupUri, error: error, look: look?.call(over));
  }
}
