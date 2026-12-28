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

// Bundled English (en) UI strings for the auth_sdk keys whose humanized
// fallback is NOT their copy.
//
// Keys are BACKEND translation keys (the values TrKeys constants hold),
// not Dart field names. Served-translation rows from the backend always
// win; these values are the offline/unseeded fallback consulted by
// base_sdk's BundledTranslations registry before the humanized-key
// fallback (AppHelpers.getTranslation). Registered at boot by this SDK's
// manifest.json boot_hooks entry `auth_en_bundled_translations`.
//
// Why this map exists: base_sdk bundles no `en` map at all, on the
// grounds that English "survives through the humanized-key fallback".
// That holds for keys named after their copy (`reset_password` ->
// "Reset password", `forgot_password` -> "Forgot password") and fails for
// keys that NAME a string instead of spelling it: `reset_password_phone_text`
// humanizes to the literal "Reset password phone text", which is what every app
// shell's guided tour rendered on the reset-password sheet (demo builds
// take their served map from comms_sdk's MockSettingsRepository, a
// hand-picked handful of rows that never included this key). Only such
// keys belong here; a key whose humanized form already reads as its copy
// gains nothing from a row.
const Map<String, String> kAuthEnTranslations = {
  'auth_or': 'OR',
  'auth_continue_with_google': 'Continue with Google',
  'auth_continue_with_facebook': 'Continue with Facebook',
  'auth_continue_with_apple': 'Continue with Apple',
  'auth_continue_with_email': 'Continue with email',
  'auth_create_an_account': 'Create an account',
  'auth_continue_accepts_terms': 'By continuing you accept the Terms and Privacy Policy',
  'auth_continue_terms_lead': 'By continuing you accept the',
  'auth_two_factor_tag': 'Two-factor',
  'auth_two_factor_title': 'Enter your code',
  'auth_two_factor_sub': 'Type the 6-digit code from your authenticator app.',
  'auth_two_factor_first_sub': 'Add this account to your authenticator app first, also when it has an older entry for it. Then type the 6-digit code of the new entry.',
  'auth_two_factor_add_app': 'Add to my authenticator app',
  'auth_two_factor_copied': 'Set-up link copied. Paste it into your authenticator app.',
  'auth_two_factor_sign_in': 'Sign in',
  'auth_two_factor_wrong_code': "That code didn't work. Try the newest one.",
  'auth_two_factor_wrong_first_code': "That code didn't work. An older entry no longer counts: tap Add to my authenticator app, then type the code of the new entry.",
  'auth_code_sent_to': 'We sent a 6-digit code to',
  'auth_code_late': 'Not there yet? It can take a few minutes. Look in spam too.',
  'auth_code_sent_again': "We've sent a new code. Either code works.",
  'auth_reset_title': 'Choose a new password',
  'auth_reset_sub': "Type your email and we'll send you a 6-digit code.",
  'auth_reset_send': 'Send me a code',
  'auth_reset_back': 'Back to sign in',
  'auth_reset_code_title': 'Check your email',
  'auth_reset_code_sub': 'If that email has an account, a 6-digit code is on its way. It works once, for 10 minutes.',
  'auth_reset_code_label': '6-digit code',
  'auth_reset_new_password': 'New password',
  'auth_reset_new_password_hint': 'At least 8 characters.',
  'auth_reset_save': 'Save new password',
  'auth_reset_send_again': 'Send a new code',
  'auth_reset_other_email': 'Use another email',
  'auth_reset_sent_again': "We've sent a new code. Only the newest one works.",
  'auth_reset_done_title': 'Your new password is saved',
  'auth_reset_done_sub': "You're signed out everywhere else. Sign in with your new password.",
  'auth_reset_problem_email': "That doesn't look like an email address.",
  'auth_reset_problem_code': "That code didn't work. Check it, or send a new one.",
  'auth_reset_problem_short': 'Your new password needs at least 8 characters.',
  'auth_reset_problem_wait': 'Too many tries. Wait a few minutes, then try again.',
  'auth_reset_problem_later': 'Something went wrong on our side. Try again in a minute.',
  'reset_password_phone_text':
      'Enter the phone number for your account and we will send you a '
          'code to reset your password.',
  'reset_password_either_text':
      'Enter the email address or phone number for your account and we '
          'will send you a code to reset your password.',
};
