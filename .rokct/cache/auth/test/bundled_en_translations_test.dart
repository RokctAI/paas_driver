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

// Regression guard for the reset-password sheet's copy. Every app shell's
// guided tour rendered the literal "Reset password text" there: base_sdk
// bundles no `en` map, the demo served map (comms_sdk's
// MockSettingsRepository) never carried `reset_password_text`, and the
// humanized-key fallback only produces real copy for keys named after
// their copy. auth_sdk now bundles the English row and registers it via a
// manifest boot hook; this test pins both halves, because the hook is
// DATA in manifest.json - a typo there is dropped silently at compose
// time, not caught by the analyzer.

import 'dart:convert';
import 'dart:io';

import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/bundled_translations.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:auth_sdk/src/translations/auth_en_translations.dart';

void main() {
  group('kAuthEnTranslations', () {
    test(
        'the phone field and the email or phone field each promise what is '
        'sent: a code', () {
      expect(
        kAuthEnTranslations[TrKeys.resetPasswordPhoneText],
        'Enter the phone number for your account and we will send you a '
        'code to reset your password.',
      );
      expect(
        kAuthEnTranslations[TrKeys.resetPasswordEitherText],
        'Enter the email address or phone number for your account and we '
        'will send you a code to reset your password.',
      );
      expect(kAuthEnTranslations[TrKeys.resetPasswordPhoneText],
          isNot(contains('email')));
      expect(kAuthEnTranslations[TrKeys.resetPasswordPhoneText],
          isNot(contains('link')));
    });

    test('every row is real copy, not the humanized key', () {
      // A row whose value equals the humanized key adds nothing over the
      // fallback and hides the keys that actually need copy.
      kAuthEnTranslations.forEach((key, value) {
        expect(value.trim(), isNotEmpty, reason: key);
        expect(value, isNot(AppHelpers.humanizeTrKey(key)), reason: key);
      });
    });

    test('every key is a backend key this SDK renders', () {
      // Keys are backend translation keys (TrKeys VALUES), and each must be
      // referenced from lib/ - a row for a key nothing renders is dead
      // weight the seeder would still offer the backend.
      final sources = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.contains('/translations/'))
          .map((f) => f.readAsStringSync())
          .join('\n');
      const constantsByKey = <String, String>{
        'reset_password_phone_text': 'resetPasswordPhoneText',
        'reset_password_either_text': 'resetPasswordEitherText',
        // AuthTrKeys (auth_tr_keys.dart): "AuthTrKeys.x" contains "TrKeys.x".
        'auth_continue_terms_lead': 'continueTermsLead',
        'auth_continue_with_email': 'continueWithEmail',
        'auth_continue_with_google': 'continueWithGoogle',
        'auth_continue_with_facebook': 'continueWithFacebook',
        'auth_continue_with_apple': 'continueWithApple',
        'auth_or': 'or',
        'auth_create_an_account': 'createAnAccount',
        'auth_continue_accepts_terms': 'statementTerms',
        // The two-factor code sheet (two_factor_code_sheet.dart).
        'auth_two_factor_tag': 'twoFactorTag',
        'auth_two_factor_title': 'twoFactorTitle',
        'auth_two_factor_sub': 'twoFactorSub',
        'auth_two_factor_first_sub': 'twoFactorFirstSub',
        'auth_two_factor_add_app': 'twoFactorAddApp',
        'auth_two_factor_copied': 'twoFactorCopied',
        'auth_two_factor_sign_in': 'twoFactorSignIn',
        'auth_two_factor_wrong_code': 'twoFactorWrongCode',
        'auth_two_factor_wrong_first_code': 'twoFactorWrongFirstCode',
        // The emailed code of a sign-up (register_confirmation_page.dart).
        'auth_code_sent_to': 'codeSentTo',
        'auth_code_late': 'codeLate',
        'auth_code_sent_again': 'codeSentAgain',
        // "Forgot password?" by email (email_reset_sheet.dart).
        'auth_reset_title': 'resetTitle',
        'auth_reset_sub': 'resetSub',
        'auth_reset_send': 'resetSend',
        'auth_reset_back': 'resetBack',
        'auth_reset_code_title': 'resetCodeTitle',
        'auth_reset_code_sub': 'resetCodeSub',
        'auth_reset_code_label': 'resetCodeLabel',
        'auth_reset_new_password': 'resetNewPassword',
        'auth_reset_new_password_hint': 'resetNewPasswordHint',
        'auth_reset_save': 'resetSave',
        'auth_reset_send_again': 'resetSendAgain',
        'auth_reset_other_email': 'resetOtherEmail',
        'auth_reset_sent_again': 'resetSentAgain',
        'auth_reset_done_title': 'resetDoneTitle',
        'auth_reset_done_sub': 'resetDoneSub',
        'auth_reset_problem_email': 'resetProblemEmail',
        'auth_reset_problem_code': 'resetProblemCode',
        'auth_reset_problem_short': 'resetProblemShort',
        'auth_reset_problem_wait': 'resetProblemWait',
        'auth_reset_problem_later': 'resetProblemLater',
      };
      for (final key in kAuthEnTranslations.keys) {
        final constant = constantsByKey[key];
        expect(constant, isNotNull,
            reason: '$key has no TrKeys constant listed in this test');
        expect(sources, contains('TrKeys.$constant'),
            reason: '$key ($constant) is not rendered anywhere in lib/');
      }
    });

    test('resolves through BundledTranslations once registered', () {
      BundledTranslations.register('en', kAuthEnTranslations);
      expect(
        BundledTranslations.lookup('en', TrKeys.resetPasswordPhoneText),
        kAuthEnTranslations[TrKeys.resetPasswordPhoneText],
      );
      // fallbackLanguages() lists English once even though `en` now has a
      // bundled map: the picker must not grow a second "English" row.
      final english = BundledTranslations.fallbackLanguages()
          .where((l) => l.locale == 'en');
      expect(english.length, 1);
    });
  });

  group('manifest boot hook', () {
    final manifest = jsonDecode(File('manifest.json').readAsStringSync())
        as Map<String, dynamic>;
    final hooks = ((manifest['boot_hooks'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();

    test('registers the bundled en map at boot', () {
      final hook = hooks.singleWhere(
        (h) => h['id'] == 'auth_en_bundled_translations',
        orElse: () => <String, dynamic>{},
      );
      expect(hook, isNotEmpty,
          reason: 'boot_hooks lost the auth_en_bundled_translations entry');
      expect(hook['body'],
          "BundledTranslations.register('en', kAuthEnTranslations);");
      // Neither symbol is exported by the auth_sdk barrel every composed
      // main.dart already imports, so the hook must carry its own imports
      // (src paths, the lms_sdk pattern) or the composed shell does not
      // analyze.
      final imports = (hook['imports'] as List).cast<String>();
      expect(
        imports,
        containsAll([
          "import 'package:base_sdk/src/services/bundled_translations.dart';",
          "import 'package:auth_sdk/src/translations/auth_en_translations.dart';",
        ]),
      );
    });

    test('hook ids and orders stay unique', () {
      final ids = hooks.map((h) => h['id']).toList();
      expect(ids.toSet().length, ids.length, reason: 'duplicate hook id');
      final orders = hooks.map((h) => h['order']).toList();
      expect(orders.toSet().length, orders.length,
          reason: 'duplicate hook order');
    });
  });
}
