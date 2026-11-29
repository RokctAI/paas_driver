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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/app_bars/app_bar_bottom_sheet.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/buttons/forgot_text_button.dart';
import 'package:base_sdk/src/presentation/components/buttons/social_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:base_sdk/src/presentation/components/text_fields/outline_bordered_text_field.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/reset/reset_password_page.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:auth_sdk/src/common/application/auth/auth.dart';
import 'package:auth_sdk/src/common/services/platform_support.dart';

/// The "Keep me logged in" checkbox is not offered: no code reads it.
const bool _showKeepLoggedIn = false;

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialLogin});

  /// The email (or email-or-phone) to start the sign-in field with: the
  /// account a "Welcome back" tap chose. Null starts it empty.
  final String? initialLogin;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> key = GlobalKey<FormState>();

  // Add local SignUpType variable to track the current state
  SignUpType currentSignUpType = AppConstants.signUpType;

  /// The kept login, unless it is a phone number and this form's field takes
  /// only an email (it would only show "not a valid email").
  String? get _prefill {
    final login = widget.initialLogin;
    if (login == null || login.isEmpty) return null;
    if (currentSignUpType == SignUpType.email && !login.contains('@')) {
      return null;
    }
    return login;
  }

  @override
  void initState() {
    super.initState();
    final login = _prefill;
    if (login != null) {
      // Fills the email and email-or-phone fields; a phone-only field is
      // left for the user to type.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(loginProvider.notifier).setEmail(login);
      });
    }
  }

  // Method to toggle between phone and email sign up types
  void toggleSignUpType() {
    setState(() {
      if (currentSignUpType == SignUpType.phone) {
        currentSignUpType = SignUpType.email;
      } else {
        currentSignUpType = SignUpType.phone;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final event = ref.read(loginProvider.notifier);
    final state = ref.watch(loginProvider);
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
                mainAxisSize: MainAxisSize.max,
                children: [
                  Form(
                    key: key,
                    child: Column(
                      children: [
                        AppBarBottomSheet(
                          title: AppHelpers.getTranslation(TrKeys.login),
                        ),

                        // Add segmented control for iOS
                        if (isIOS)
                          Container(
                            margin: EdgeInsets.symmetric(vertical: 16.h),
                            child: CupertinoSegmentedControl<SignUpType>(
                              children: {
                                SignUpType.phone: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20.w,
                                  ),
                                  child: Text(
                                    AppHelpers.getTranslation(TrKeys.phone),
                                  ),
                                ),
                                SignUpType.email: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20.w,
                                  ),
                                  child: Text(
                                    AppHelpers.getTranslation(TrKeys.email),
                                  ),
                                ),
                              },
                              onValueChanged: (SignUpType value) {
                                setState(() {
                                  currentSignUpType = value;
                                });
                              },
                              groupValue: currentSignUpType,
                            ),
                          ),

                        if (currentSignUpType == SignUpType.phone)
                          Directionality(
                            textDirection: isLtr
                                ? TextDirection.ltr
                                : TextDirection.rtl,
                            child: IntlPhoneField(
                              style: TextStyle(color: AppStyle.inkFor(Theme.of(context).brightness)),
                              dropdownTextStyle: TextStyle(
                                color: AppStyle.inkFor(Theme.of(context).brightness),
                              ),
                              onChanged: (phoneNum) {
                                event.setEmail(phoneNum.completeNumber);
                              },
                              disableLengthCheck:
                                  !AppConstants.isNumberLengthAlwaysSame,
                              validator: (s) {
                                if (AppConstants.isNumberLengthAlwaysSame &&
                                    (s?.isValidNumber() ?? true)) {
                                  return AppHelpers.getTranslation(
                                    TrKeys.phoneNumberIsNotValid,
                                  );
                                }
                                return null;
                              },
                              keyboardType: TextInputType.phone,
                              initialCountryCode: AppConstants.countryCodeISO,
                              invalidNumberMessage: AppHelpers.getTranslation(
                                TrKeys.phoneNumberIsNotValid,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              showCountryFlag: AppConstants.showFlag,
                              showDropdownIcon: AppConstants.showArrowIcon,
                              autovalidateMode:
                                  AppConstants.isNumberLengthAlwaysSame
                                  ? AutovalidateMode.onUserInteraction
                                  : AutovalidateMode.disabled,
                              textAlignVertical: TextAlignVertical.center,
                              decoration: InputDecoration(
                                counterText: '',
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide.merge(
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                  ),
                                ),
                                errorBorder: UnderlineInputBorder(
                                  borderSide: BorderSide.merge(
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                  ),
                                ),
                                border: const UnderlineInputBorder(),
                                focusedErrorBorder:
                                    const UnderlineInputBorder(),
                                disabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide.merge(
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                    const BorderSide(
                                      color: AppStyle.differBorderColor,
                                    ),
                                  ),
                                ),
                                focusedBorder: const UnderlineInputBorder(),
                              ),
                            ),
                          ),
                        if (currentSignUpType == SignUpType.both)
                          OutlinedBorderTextField(
                            textCapitalization: TextCapitalization.none,
                            label: AppHelpers.getTranslation(
                              TrKeys.emailOrPhoneNumber,
                            ).toUpperCase(),
                            initialText: _prefill,
                            onChanged: event.setEmail,
                            isError: state.isEmailNotValid,
                            validation: (s) {
                              if (s?.isEmpty ?? true) {
                                return AppHelpers.getTranslation(
                                  TrKeys.emailIsNotValid,
                                );
                              }
                              return null;
                            },
                            descriptionText: state.isEmailNotValid
                                ? AppHelpers.getTranslation(
                                    TrKeys.emailIsNotValid,
                                  )
                                : null,
                          ),
                        if (currentSignUpType == SignUpType.email)
                          OutlinedBorderTextField(
                            textCapitalization: TextCapitalization.none,
                            label: AppHelpers.getTranslation(TrKeys.email)
                                .toUpperCase(),
                            initialText: _prefill,
                            onChanged: event.setEmail,
                            isError: state.isEmailNotValid,
                            validation: (s) {
                              if (s?.isEmpty ?? true) {
                                return AppHelpers.getTranslation(
                                  TrKeys.emailIsNotValid,
                                );
                              }
                              return null;
                            },
                            descriptionText: state.isEmailNotValid
                                ? AppHelpers.getTranslation(
                                    TrKeys.emailIsNotValid,
                                  )
                                : null,
                          ),
                        34.verticalSpace,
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
                              color: AppStyle.secondaryInkFor(Theme.of(context).brightness),
                              size: 20.r,
                            ),
                            onPressed: () =>
                                event.setShowPassword(!state.showPassword),
                          ),
                          onChanged: event.setPassword,
                          isError: state.isPasswordNotValid,
                          descriptionText: state.isPasswordNotValid
                              ? AppHelpers.getTranslation(
                                  TrKeys
                                      .passwordShouldContainMinimum8Characters,
                                )
                              : null,
                        ),
                        30.verticalSpace,
                        Row(
                          mainAxisAlignment: _showKeepLoggedIn
                              ? MainAxisAlignment.spaceBetween
                              : MainAxisAlignment.end,
                          children: [
                            // "Keep me logged in" is hidden: nothing reads
                            // the choice (a session is always kept), so the
                            // checkbox only pretended to do something.
                            if (_showKeepLoggedIn)
                              Row(
                                children: [
                                  SizedBox(
                                    height: 20.h,
                                    width: 20.w,
                                    child: Checkbox(
                                      side: BorderSide(
                                        color: AppStyle.secondaryInkFor(Theme.of(context).brightness),
                                        width: 2.r,
                                      ),
                                      activeColor: AppStyle.inkFor(Theme.of(context).brightness),
                                      checkColor: AppStyle.blackColor,
                                      value: state.isKeepLogin,
                                      onChanged: (value) =>
                                          event.setKeepLogin(value!),
                                    ),
                                  ),
                                  8.horizontalSpace,
                                  Text(
                                    AppHelpers.getTranslation(TrKeys.keepLogged),
                                    style: AppStyle.interNormal(
                                      size: 12.sp,
                                      color: AppStyle.inkFor(Theme.of(context).brightness),
                                    ),
                                  ),
                                ],
                              ),
                            ForgotTextButton(
                              title: AppHelpers.getTranslation(
                                TrKeys.forgotPassword,
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                AppHelpers.showCustomModalBottomSheet(
                                  context: context,
                                  modal: const ResetPasswordPage(),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 30.h),
                        child: CustomButton(
                          isLoading: state.isLoading,
                          title: AppHelpers.getTranslation(TrKeys.login),
                          // The sheet's ink, not the brand colour (Ray, 2026-11-29:
                          // an orange login sheet over a white login screen).
                          background: AppStyle.inkFor(Theme.of(context).brightness),
                          textColor: (Theme.of(context).brightness == Brightness.dark ? AppStyle.black : AppStyle.white),
                          onPressed: () {
                            if (key.currentState?.validate() ?? false) {
                              event.login(context);
                            }
                          },
                        ),
                      ),
                      32.verticalSpace,
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Divider(
                              color: AppStyle.strokeFor(Theme.of(context).brightness).withOpacity(0.18),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 12, left: 12),
                            child: Text(
                              AppHelpers.getTranslation(TrKeys.orAccessQuickly),
                              style: AppStyle.interNormal(
                                size: 12.sp,
                                color: AppStyle.textGrey,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: AppStyle.strokeFor(Theme.of(context).brightness).withOpacity(0.18),
                            ),
                          ),
                        ],
                      ),
                      22.verticalSpace,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          if (isIOS && appleAndFacebookSignInVerified)
                            SocialButton(
                              iconData: Remix.apple_fill,
                              onPressed: () {
                                event.loginWithApple(context);
                              },
                              title: "Apple",
                            ),
                          // Add toggle button for email/phone when on Android
                          // (and on iOS while the Apple button is hidden)
                          if (!isIOS || !appleAndFacebookSignInVerified)
                            SocialButton(
                              iconData: currentSignUpType == SignUpType.phone
                                  ? Remix.mail_fill
                                  : Remix.phone_fill,
                              onPressed: toggleSignUpType,
                              title: AppHelpers.getTranslation(
                                currentSignUpType == SignUpType.phone
                                    ? TrKeys.email
                                    : TrKeys.phone,
                              ),
                            ),
                          // No Windows/Linux implementation for these
                          // plugins — hide instead of throwing on tap.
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
                      // Demo builds show NO demo-credentials hint (product
                      // decision, Ray 2026-08-22). The old isDemo-gated
                      // Login/Password hint that rendered
                      // AppConstants.demoUserLogin/demoUserPassword here was
                      // removed; the constants and the login/password
                      // translation keys stay for their other uses.
                      22.verticalSpace,
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
