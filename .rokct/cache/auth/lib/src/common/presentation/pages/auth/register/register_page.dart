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

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/buttons/social_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:base_sdk/src/presentation/components/text_fields/outline_bordered_text_field.dart';
import 'package:base_sdk/src/navigation/embedded_widgets.dart';
import 'package:base_sdk/src/presentation/theme/theme.dart';
import 'package:auth_sdk/src/common/application/auth/auth.dart';
import 'package:auth_sdk/src/common/services/platform_support.dart';
import 'package:auth_sdk/src/common/services/registration_config.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';

/// TrKeys-style keys for the register form's terms line and the
/// composition-gated date-of-birth field (same convention as
/// [trOfflineSignUpDeferred]): backend translations can override them;
/// AppHelpers.getTranslation's fallback renders them as "By creating an
/// account you agree to the", "Date of birth" and "Date of birth is
/// required".
const String trByCreatingAnAccountYouAgreeToThe =
    'by_creating_an_account_you_agree_to_the';
const String trDateOfBirth = 'date_of_birth';
const String trDateOfBirthIsRequired = 'date_of_birth_is_required';

@RoutePage()
class RegisterPage extends ConsumerStatefulWidget {
  final bool isOnlyEmail;

  const RegisterPage({super.key, required this.isOnlyEmail});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  // Composition-gated date of birth (AuthRegistrationConfig.collectsBirthDate;
  // OFF unless the app's home SDK asked for it). Page-local on purpose: the
  // freezed RegisterState is generated code, and the value only needs to
  // reach the register_user payload (via RegistrationTerms) once, on submit.
  DateTime? _birthDate;
  bool _birthDateMissing = false;

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      // Preselect the adult/minor boundary — the least-scrolling start for
      // both an adult and a school-age student.
      initialDate: _birthDate ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _birthDateMissing = false;
      });
    }
  }

  late final VoidCallback? _openTerms;
  late final VoidCallback? _openPrivacy;

  @override
  void initState() {
    super.initState();
    _openTerms = AuthLegalTexts.openTerms ??
        _opens(() => EmbeddedWidgets.I.termPage());
    _openPrivacy = AuthLegalTexts.openPrivacy ??
        _opens(() => EmbeddedWidgets.I.policyPage());
    _readVersions();
  }

  /// Which texts the person can read behind the links, for the server to
  /// write down beside their yes. The form never waits for it.
  Future<void> _readVersions() async {
    final ask = AuthLegalTexts.versions;
    if (ask == null) return;
    try {
      RegistrationTerms.version = await ask();
    } catch (_) {
      RegistrationTerms.version = null;
    }
  }

  /// Opens a page of another SDK, or null when this app doesn't have it: the
  /// registry says so with a [StateError] (see LoginEmbeddedSlots).
  VoidCallback? _opens(Widget Function() page) {
    try {
      final Widget found = page();
      return () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => found),
          );
    } on StateError {
      return null;
    }
  }

  /// The inline acceptance line under the register action (there is no
  /// separate terms step, checkbox or forced read: the register action
  /// itself records the acceptance server-side). The links open the app's
  /// own texts ([AuthLegalTexts]), else the embedded terms/policy pages the
  /// login footer links to; a name with nothing behind it is plain words.
  Widget _termsLine(BuildContext context) {
    final plain = AppStyle.interNormal(size: 12.sp, color: AppStyle.textGrey);
    Widget name(String trKey, VoidCallback? open) {
      final words = Text(
        AppHelpers.getTranslation(trKey),
        style: open == null
            ? plain
            : plain.copyWith(decoration: TextDecoration.underline),
      );
      return open == null ? words : InkWell(onTap: open, child: words);
    }

    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            "${AppHelpers.getTranslation(trByCreatingAnAccountYouAgreeToThe)} ",
            style: plain,
          ),
          name(TrKeys.terms, _openTerms),
          Text(" & ", style: plain),
          name(TrKeys.privacyPolicy, _openPrivacy),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final event = ref.read(registerProvider.notifier);
    final state = ref.watch(registerProvider);
    final bool isDarkMode = LocalStorage.getAppThemeMode();
    final bool isLtr = LocalStorage.getLangLtr();
    final bool isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return Directionality(
      textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
      child: KeyboardDismisser(
        child: Container(
          margin: MediaQuery.of(context).viewInsets,
          decoration: BoxDecoration(
            color: AppStyle.surfaceFor(Theme.of(context).brightness),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.r),
              topRight: Radius.circular(24.r),
            ),
          ),
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    children: [
                      AppSheetHead(icon: Remix.user_add_line, title: AppHelpers.getTranslation(TrKeys.register)),

                      // Email only: the server can't text a code yet, so a
                      // sign-up with just a phone number could never be
                      // finished (queue item 476).
                      if (widget.isOnlyEmail)
                        OutlinedBorderTextField(
                          label: AppHelpers.getTranslation(TrKeys.email)
                              .toUpperCase(),
                          textCapitalization: TextCapitalization.none,
                          onChanged: event.setEmail,
                          isError: state.isEmailInvalid,
                          descriptionText: state.isEmailInvalid
                              ? AppHelpers.getTranslation(
                                  TrKeys.emailIsNotValid,
                                )
                              : null,
                        ),
                      if (!widget.isOnlyEmail)
                        Column(
                          children: [
                            30.verticalSpace,
                            OutlinedBorderTextField(
                              label: AppHelpers.getTranslation(
                                TrKeys.phoneNumber,
                              ).toUpperCase(),
                              onChanged: event.setPhone,
                            ),
                            30.verticalSpace,
                            // Split the row by the SHEET's width, not the
                            // window's: the old half-of-window SizedBoxes
                            // overflowed the width-clamped bottom sheet
                            // (AppBreakpoints.sheetMaxWidth) on wide
                            // windows, pushing the surname field out of
                            // view. Expanded halves with the same 8px gap
                            // are pixel-identical on phones, where the
                            // sheet spans the window.
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedBorderTextField(
                                    label: AppHelpers.getTranslation(
                                      TrKeys.firstname,
                                    ).toUpperCase(),
                                    onChanged: (name) =>
                                        event.setFirstName(name),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedBorderTextField(
                                    label: AppHelpers.getTranslation(
                                      TrKeys.surname,
                                    ).toUpperCase(),
                                    onChanged: (name) => event.setLatName(name),
                                  ),
                                ),
                              ],
                            ),
                            30.verticalSpace,
                            OutlinedBorderTextField(
                              label: AppHelpers.getTranslation(TrKeys.password)
                                  .toUpperCase(),
                              obscure: state.showPassword,
                              suffixIcon: IconButton(
                                splashRadius: 25,
                                icon: Icon(
                                  state.showPassword
                                      ? Remix.eye_line
                                      : Remix.eye_close_line,
                                  color: isDarkMode
                                      ? AppStyle.black
                                      : AppStyle.hintColor,
                                  size: 20.r,
                                ),
                                onPressed: () => event.toggleShowPassword(),
                              ),
                              onChanged: (name) => event.setPassword(name),
                              isError: state.isPasswordInvalid,
                              descriptionText: state.isPasswordInvalid
                                  ? AppHelpers.getTranslation(
                                      TrKeys
                                          .passwordShouldContainMinimum8Characters,
                                    )
                                  : null,
                            ),
                            34.verticalSpace,
                            OutlinedBorderTextField(
                              label: AppHelpers.getTranslation(TrKeys.password)
                                  .toUpperCase(),
                              obscure: state.showConfirmPassword,
                              suffixIcon: IconButton(
                                splashRadius: 25,
                                icon: Icon(
                                  state.showConfirmPassword
                                      ? Remix.eye_line
                                      : Remix.eye_close_line,
                                  color: isDarkMode
                                      ? AppStyle.black
                                      : AppStyle.hintColor,
                                  size: 20.r,
                                ),
                                onPressed: () =>
                                    event.toggleShowConfirmPassword(),
                              ),
                              onChanged: (name) =>
                                  event.setConfirmPassword(name),
                              isError: state.isConfirmPasswordInvalid,
                              descriptionText: state.isConfirmPasswordInvalid
                                  ? AppHelpers.getTranslation(
                                      TrKeys.confirmPasswordIsNotTheSame,
                                    )
                                  : null,
                            ),
                            30.verticalSpace,
                            OutlinedBorderTextField(
                              label: AppHelpers.getTranslation(TrKeys.referral)
                                  .toUpperCase(),
                              onChanged: event.setReferral,
                            ),
                            // Composition-gated date of birth (see
                            // AuthRegistrationConfig): tap-to-pick, no free
                            // typing, so the stored value is always a real
                            // past date.
                            if (AuthRegistrationConfig.collectsBirthDate) ...[
                              30.verticalSpace,
                              InkWell(
                                onTap: _pickBirthDate,
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: AppHelpers.getTranslation(
                                      trDateOfBirth,
                                    ).toUpperCase(),
                                    labelStyle: TextStyle(
                                      color: AppStyle.hintColor,
                                    ),
                                    border: const UnderlineInputBorder(),
                                    enabledBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: AppStyle.differBorderColor,
                                      ),
                                    ),
                                    errorText: _birthDateMissing
                                        ? AppHelpers.getTranslation(
                                            trDateOfBirthIsRequired,
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    _birthDate == null
                                        ? ' '
                                        : RegistrationTerms.formatBirthDate(
                                            _birthDate!,
                                          ),
                                    style: TextStyle(
                                      color: AppStyle.inkFor(Theme.of(context).brightness),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 30.h),
                    child: CustomButton(
                      isLoading: state.isLoading,
                      title: AppHelpers.getTranslation(TrKeys.register),
                      // The sheet's ink, not the brand colour (Ray, 2026-11-29:
                      // an orange login sheet over a white login screen).
                      background: AppStyle.inkFor(Theme.of(context).brightness),
                      textColor: (Theme.of(context).brightness == Brightness.dark ? AppStyle.black : AppStyle.white),
                      onPressed: () {
                        if (widget.isOnlyEmail) {
                          // Email sign-up: email -> details form ->
                          // register_user creates the account and emails
                          // the code -> code sheet (see
                          // RegisterNotifier.register). The code can only
                          // be asked for once the account exists.
                          event.sendCode(context, () {
                            Navigator.pop(context);
                            showAppSheet(context, (_) => RegisterPage(isOnlyEmail: false), scroll: false);
                          });
                        } else {
                          if (AuthRegistrationConfig.collectsBirthDate &&
                              _birthDate == null) {
                            setState(() => _birthDateMissing = true);
                            return;
                          }
                          // Creating the account IS the acceptance (the
                          // inline terms line under this button):
                          // register_user records it server-side from
                          // these slots.
                          RegistrationTerms.termsAccepted = true;
                          RegistrationTerms.birthDate = _birthDate;
                          event.register(context);
                        }
                      },
                    ),
                  ),
                  _termsLine(context),
                  widget.isOnlyEmail && supportsSocialSignIn
                      ? Column(
                          children: [
                            32.verticalSpace,
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Divider(
                                    color: AppStyle.strokeFor(Theme.of(context).brightness).withOpacity(
                                      0.18,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: 12,
                                    left: 12,
                                  ),
                                  child: Text(
                                    AppHelpers.getTranslation(
                                      TrKeys.orAccessQuickly,
                                    ),
                                    style: AppStyle.interNormal(
                                      size: 12.sp,
                                      color: AppStyle.textGrey,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: AppStyle.strokeFor(Theme.of(context).brightness).withOpacity(
                                      0.18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            22.verticalSpace,
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                // Apple and Facebook stay hidden until
                                // they have a verified backend path.
                                if (isIOS && appleAndFacebookSignInVerified)
                                  SocialButton(
                                    iconData: Remix.apple_fill,
                                    onPressed: () {
                                      event.loginWithApple(context);
                                    },
                                    title: "Apple",
                                  ),
                                // No Windows/Linux implementation for
                                // these plugins — hide instead of
                                // throwing on tap.
                                if (supportsSocialSignIn &&
                                    appleAndFacebookSignInVerified)
                                  SocialButton(
                                    iconData: Remix.facebook_fill,
                                    onPressed: () {
                                      event.loginWithFacebook(context);
                                    },
                                    title: "Facebook",
                                  ),
                                if (supportsSocialSignIn)
                                  SocialButton(
                                    iconData: Remix.google_fill,
                                    onPressed: () {
                                      event.loginWithGoogle(context);
                                    },
                                    title: "Google",
                                  ),
                              ],
                            ),
                            22.verticalSpace,
                          ],
                        )
                      : SizedBox(height: 32.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
