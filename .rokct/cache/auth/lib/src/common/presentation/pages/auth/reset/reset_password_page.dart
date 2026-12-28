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

import '../phone_check.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:base_sdk/src/services/enums.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:base_sdk/src/models/data/user.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:base_sdk/src/presentation/components/text_fields/outline_bordered_text_field.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/confirmation/register_confirmation_page.dart';
import 'package:base_sdk/src/presentation/theme/theme.dart';
import 'package:auth_sdk/src/common/application/auth/auth.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/reset/email_reset_sheet.dart';
import 'package:auth_sdk/src/common/services/entry_config.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:remixicon/remixicon.dart';

/// "Forgot password?". By email it is [EmailResetSheet]; this sheet's own
/// field is for an app, or a person, that signs in with a phone number.
@RoutePage()
class ResetPasswordPage extends ConsumerWidget {
  const ResetPasswordPage({super.key, this.signUpType, this.initialEmail, this.onSignIn});

  /// The way the person was signing in; null is the app's own start.
  final SignUpType? signUpType;

  /// What they typed there, or null for the signed-in account's email.
  final String? initialEmail;

  /// See [EmailResetSheet.onSignIn].
  final void Function(BuildContext context, String email)? onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SignUpType type = signUpType ?? AuthEntryConfig.startSignUpType;
    if (type == SignUpType.email) {
      return EmailResetSheet(
        initialEmail: initialEmail ?? LocalStorage.getUser()?.email,
        onSignIn: onSignIn,
      );
    }
    final notifier = ref.read(resetPasswordProvider.notifier);
    final state = ref.watch(resetPasswordProvider);
    final bool isLtr = LocalStorage.getLangLtr();
    // A BuildContext lookup for the mode, not the app-wide AppStyle.isDark
    // static behind AppStyle.surfaceDark/textDarkSecondary/textPrimary (Ray,
    // 2026-09-19: "glance doesnt change test immediately untill you come back
    // if you switched theme mode" — the same defect, found here by the fleet
    // audit that followed).
    //
    // This sheet resolved nothing from the context that a theme-mode flip
    // touches: its surface, its instruction copy and the phone field's ink
    // all came from AppStyle's statics, and its only other context reads are
    // MediaQuery's view insets and safe-area padding, neither of which
    // changes with the mode. A mutable static is not an inherited widget, so
    // the flip scheduled no rebuild of this element and the sheet kept the
    // previous mode's colours while it stayed open. The resetPasswordProvider
    // it watches is a feature notifier that a theme-mode change never
    // notifies, so that is no rebuild trigger either. Reading the inherited
    // theme here makes this element a dependent, so the mode change itself
    // restyles the sheet in place.
    final Brightness brightness = Theme.of(context).brightness;
    ref.listen(resetPasswordProvider, (previous, next) {
      if (previous!.isSuccess != next.isSuccess && next.isSuccess) {
        Navigator.pop(context);
        showAppSheet(context, (_) => RegisterConfirmationPage(
            verificationId: next.verifyId,
            userModel: UserModel(email: state.email),
            isResetPassword: true,
          ), scroll: false);
      }
    });
    return Directionality(
      textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
      child: AbsorbPointer(
        absorbing: state.isLoading,
        child: KeyboardDismisser(
          child: Container(
            padding: MediaQuery.of(context).viewInsets,
            decoration: BoxDecoration(
              color: AppStyle.surfaceFor(brightness),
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
                        AppSheetHead(icon: Remix.lock_password_line, title: AppHelpers.getTranslation(
                            TrKeys.resetPassword,
                          )),
                        // Copy that matches the field below (phone / email
                        // / either) and what the backend sends for it.
                        Text(
                          AppHelpers.getTranslation(
                            type == SignUpType.phone
                                ? TrKeys.resetPasswordPhoneText
                                : TrKeys.resetPasswordEitherText,
                          ),
                          style: AppStyle.interRegular(
                            size: 14.sp,
                            color: AppStyle.secondaryInkFor(brightness),
                          ),
                        ),
                        40.verticalSpace,
                        if (type == SignUpType.phone)
                          Directionality(
                            textDirection:
                                isLtr ? TextDirection.ltr : TextDirection.rtl,
                            child: IntlPhoneField(
                              style: TextStyle(
                                color: AppStyle.inkFor(brightness),
                              ),
                              dropdownTextStyle: TextStyle(
                                color: AppStyle.inkFor(brightness),
                              ),
                              disableLengthCheck:
                                  !AppConstants.isNumberLengthAlwaysSame,
                              onChanged: (phoneNum) {
                                notifier.setEmail(phoneNum.completeNumber);
                              },
                              validator: (s) {
                                if (AppConstants.isNumberLengthAlwaysSame &&
                                    !phoneIsValid(s)) {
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
                        if (type == SignUpType.both)
                          OutlinedBorderTextField(
                            label: AppHelpers.getTranslation(
                              TrKeys.emailOrPhoneNumber,
                            ).toUpperCase(),
                            onChanged: notifier.setEmail,
                            isError: !state.isSuccess,
                            descriptionText: AppHelpers.getTranslation(
                              TrKeys.canNotBeEmpty,
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom,
                        top: 120.h,
                      ),
                      child: CustomButton(
                        isLoading: state.isLoading,
                        title: AppHelpers.getTranslation(TrKeys.send),
                        onPressed: () {
                          if (!notifier.checkEmail()) {
                            notifier.sendCodeToNumber(context);
                            return;
                          }
                          final email = ref.read(resetPasswordProvider).email;
                          Navigator.pop(context);
                          showAppSheet(context, (_) => EmailResetSheet(
                              initialEmail: email,
                              sendNow: true,
                              onSignIn: onSignIn,
                            ), scroll: false);
                        },
                        background: AppStyle.inkFor(brightness),
                        textColor: (brightness == Brightness.dark ? AppStyle.black : AppStyle.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
