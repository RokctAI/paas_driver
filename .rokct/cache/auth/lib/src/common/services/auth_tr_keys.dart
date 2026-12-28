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

/// Translation keys owned by auth_sdk's card login (LoginCardEntry) and its
/// two-factor code sheet (TwoFactorCodeSheet). Their
/// English and Afrikaans copy is bundled in lib/src/translations/.
class AuthTrKeys {
  AuthTrKeys._();

  static const String continueTermsLead = 'auth_continue_terms_lead';
  static const String continueWithEmail = 'auth_continue_with_email';
  static const String continueWithGoogle = 'auth_continue_with_google';
  static const String continueWithFacebook = 'auth_continue_with_facebook';
  static const String continueWithApple = 'auth_continue_with_apple';
  static const String or = 'auth_or';
  static const String createAnAccount = 'auth_create_an_account';
  static const String statementTerms = 'auth_continue_accepts_terms';

  // The two-factor code sheet at sign-in (TwoFactorCodeSheet).
  static const String twoFactorTag = 'auth_two_factor_tag';
  static const String twoFactorTitle = 'auth_two_factor_title';
  static const String twoFactorSub = 'auth_two_factor_sub';
  static const String twoFactorFirstSub = 'auth_two_factor_first_sub';
  static const String twoFactorAddApp = 'auth_two_factor_add_app';
  static const String twoFactorCopied = 'auth_two_factor_copied';
  static const String twoFactorSignIn = 'auth_two_factor_sign_in';
  static const String twoFactorWrongCode = 'auth_two_factor_wrong_code';
  static const String twoFactorWrongFirstCode = 'auth_two_factor_wrong_first_code';

  // The emailed code of a sign-up (RegisterConfirmationPage), the website's words.
  static const String codeSentTo = 'auth_code_sent_to';
  static const String codeLate = 'auth_code_late';
  static const String codeSentAgain = 'auth_code_sent_again';

  // "Forgot password?" by email (EmailResetSheet), the website's words.
  static const String resetTitle = 'auth_reset_title';
  static const String resetSub = 'auth_reset_sub';
  static const String resetSend = 'auth_reset_send';
  static const String resetBack = 'auth_reset_back';
  static const String resetCodeTitle = 'auth_reset_code_title';
  static const String resetCodeSub = 'auth_reset_code_sub';
  static const String resetCodeLabel = 'auth_reset_code_label';
  static const String resetNewPassword = 'auth_reset_new_password';
  static const String resetNewPasswordHint = 'auth_reset_new_password_hint';
  static const String resetSave = 'auth_reset_save';
  static const String resetSendAgain = 'auth_reset_send_again';
  static const String resetOtherEmail = 'auth_reset_other_email';
  static const String resetSentAgain = 'auth_reset_sent_again';
  static const String resetDoneTitle = 'auth_reset_done_title';
  static const String resetDoneSub = 'auth_reset_done_sub';
  static const String resetProblemEmail = 'auth_reset_problem_email';
  static const String resetProblemCode = 'auth_reset_problem_code';
  static const String resetProblemShort = 'auth_reset_problem_short';
  static const String resetProblemWait = 'auth_reset_problem_wait';
  static const String resetProblemLater = 'auth_reset_problem_later';
}
