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

// ignore_for_file: unused_result

import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:base_sdk/src/application/edit_profile/edit_profile_provider.dart';
import 'package:base_sdk/src/application/profile/profile_provider.dart';
import 'package:base_sdk/src/models/models.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/register/register_page.dart';
import 'package:auth_sdk/src/common/presentation/pages/auth/reset/set_password_page.dart';
import 'package:auth_sdk/src/common/services/auth_tr_keys.dart';
import 'package:sms_autofill/sms_autofill.dart';
import 'package:base_sdk/src/presentation/theme/theme.dart';
import 'package:auth_sdk/src/common/application/auth/auth.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:remixicon/remixicon.dart';

@RoutePage()
class RegisterConfirmationPage extends ConsumerStatefulWidget {
  final UserModel userModel;
  /// A password reset by a texted code (ResetPasswordPage's phone field). A
  /// reset by email has its own sheet, EmailResetSheet.
  final bool isResetPassword;
  final String verificationId;
  final bool editPhone;

  /// Deferred-OTP mode (PendingOtpGate): the account already exists on the
  /// backend — verification only lifts its unverified-account limit. On
  /// verify success the sheet just closes, and phone codes go through the backend
  /// sendOtp/verifyPhone pair even when AppConstants.isPhoneFirebase.
  final bool isDeferredOtp;

  /// Email sign-up mode: the details form already created the account
  /// (register_user sent this code), so on verify success the sheet
  /// finishes the sign-up — stores the session token verify_email_code
  /// returns and runs the registration steps — instead of opening the
  /// details form. Resends go through the existing-account resend.
  final bool isEmailSignUp;

  static const Key noteKey = ValueKey('auth.code.note');
  static const Key otherEmailKey = ValueKey('auth.code.other_email');

  const RegisterConfirmationPage({
    super.key,
    required this.userModel,
    this.isResetPassword = false,
    required this.verificationId,
    this.editPhone = false,
    this.isDeferredOtp = false,
    this.isEmailSignUp = false,
  });

  @override
  ConsumerState<RegisterConfirmationPage> createState() =>
      _RegisterConfirmationPageState();
}

class _RegisterConfirmationPageState
    extends ConsumerState<RegisterConfirmationPage> {
  /// A code that isn't there after this long gets a line that says where to
  /// look (queue item 552), counted from the last code sent.
  static const Duration _lateAfter = Duration(minutes: 1);
  Timer? _late;

  /// The line under the boxes at an email sign-up, null for none.
  String? _note;

  void _waitForCode() {
    _late?.cancel();
    if (!widget.isEmailSignUp) return;
    _late = Timer(_lateAfter, () {
      if (mounted) setState(() => _note = AuthTrKeys.codeLate);
    });
  }

  /// Back to Register: the account of a mistyped email was never proven, so
  /// signing up again with the right one is all it takes.
  void _otherEmail() {
    Navigator.pop(context);
    showAppSheet(context, (_) => const RegisterPage(isOnlyEmail: true), scroll: false);
  }

  @override
  void initState() {
    super.initState();
    _waitForCode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.refresh(registerConfirmationProvider);
      ref.read(registerConfirmationProvider.notifier).startTimer();
    });
  }

  @override
  void dispose() {
    _late?.cancel();
    super.dispose();
  }

  @override
  void deactivate() {
    ref.read(registerConfirmationProvider.notifier).disposeTimer();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(registerConfirmationProvider.notifier);
    final state = ref.watch(registerConfirmationProvider);
    final bool isDarkMode = LocalStorage.getAppThemeMode();
    final bool isLtr = LocalStorage.getLangLtr();
    // A BuildContext lookup for the mode, not the app-wide AppStyle.isDark
    // static behind AppStyle.surfaceDark/textDarkSecondary/cardDark (Ray,
    // 2026-09-19: "glance doesnt change test immediately untill you come back
    // if you switched theme mode" — the same defect, found here by the fleet
    // audit that followed).
    //
    // This sheet resolved nothing from the context that a theme-mode flip
    // touches: its surface, its "we sent a code to" copy and the confirm
    // button's idle fill all came from AppStyle's statics, and its only other
    // context reads are MediaQuery's view insets and safe-area padding,
    // neither of which changes with the mode. A mutable static is not an
    // inherited widget, so the flip scheduled no rebuild of this element and
    // the sheet kept the previous mode's colours while it stayed open — and
    // it stays open for the whole 30-second resend window. The
    // registerConfirmationProvider it watches is a feature notifier that a
    // theme-mode change never notifies, so that is no rebuild trigger
    // either. Reading the inherited theme here makes this element a
    // dependent, so the mode change itself restyles the sheet in place.
    final Brightness brightness = Theme.of(context).brightness;
    ref.listen(registerConfirmationProvider, (previous, next) {
      if (previous!.isSuccess != next.isSuccess && next.isSuccess) {
        // An email sign-up is finished by confirmCode's onVerified
        // (finishEmailSignUp). Everyone else already has an account, so
        // verification is the whole job: close the sheet and let them carry
        // on where they were. (Verify success already cleared the
        // pending_otp_verification flag, so the gate won't re-prompt.)
        if (!widget.isEmailSignUp) Navigator.pop(context);
      }
      if (previous.isResetPasswordSuccess != next.isResetPasswordSuccess &&
          next.isResetPasswordSuccess) {
        Navigator.pop(context);
        showAppSheet(context, (_) => const SetPasswordPage(), scroll: false);
      }
    });
    return Directionality(
      textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
      child: AbsorbPointer(
        absorbing: state.isLoading || state.isResending,
        child: KeyboardDismisser(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              margin: MediaQuery.of(context).viewInsets,
              decoration: BoxDecoration(
                color: AppStyle.surfaceFor(brightness),
                borderRadius: BorderRadius.all(Radius.circular(40.r)),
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
                          AppSheetHead(icon: Remix.shield_check_line, title: AppHelpers.getTranslation(widget.isEmailSignUp ? AuthTrKeys.resetCodeTitle : TrKeys.enterOtp)),
                          Text(
                            AppHelpers.getTranslation(widget.isEmailSignUp ? AuthTrKeys.codeSentTo : TrKeys.sendOtp),
                            style: AppStyle.interRegular(
                              size: 14,
                              color: AppStyle.secondaryInkFor(brightness),
                            ),
                          ),
                          Text(
                            widget.userModel.email ?? "",
                            style: AppStyle.interRegular(
                              size: 14,
                              color: AppStyle.secondaryInkFor(brightness),
                            ),
                          ),
                          40.verticalSpace,
                          SizedBox(
                            height: 64,
                            child: PinFieldAutoFill(
                              codeLength: 6,
                              currentCode: state.confirmCode,
                              onCodeChanged: notifier.setCode,
                              cursor: Cursor(
                                width: 1,
                                height: 24,
                                color: AppStyle.inkFor(brightness),
                                enabled: true,
                              ),
                              decoration: BoxLooseDecoration(
                                gapSpace: 10.r,
                                textStyle: AppStyle.interNormal(
                                  size: 15.sp,
                                  color: AppStyle.inkFor(brightness),
                                ),
                                bgColorBuilder: FixedColorBuilder(
                                  isDarkMode
                                      ? AppStyle.mainBackDark
                                      : AppStyle.transparent,
                                ),
                                strokeColorBuilder: FixedColorBuilder(
                                  state.isCodeError
                                      ? AppStyle.red
                                      : isDarkMode
                                          ? AppStyle.borderDark
                                          : AppStyle.outlineButtonBorder,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_note case final note?)
                        Padding(
                          padding: EdgeInsets.only(top: 16.h),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              AppHelpers.getTranslation(note),
                              key: RegisterConfirmationPage.noteKey,
                              textAlign: TextAlign.center,
                              style: AppStyle.interRegular(size: 14, color: AppStyle.secondaryInkFor(brightness)),
                            ),
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: widget.isEmailSignUp ? 0 : MediaQuery.paddingOf(context).bottom,
                          top: widget.isEmailSignUp ? 32.h : 120.h,
                        ),
                        // Same clamped-sheet fix as the register form's
                        // name row: flex the resend/confirm pair (1:2, 8px
                        // gap) against the SHEET's width — the old
                        // window-width thirds overflowed the width-clamped
                        // bottom sheet on wide windows. Pixel-identical on
                        // phones, where the sheet spans the window.
                        child: Row(
                          children: [
                            Expanded(
                              child: CustomButton(
                              isLoading: state.isResending,
                              // Outlined beside the filled Confirm, as on the shared sheet.
                              background: AppStyle.transparent,
                              borderColor: AppStyle.inkFor(brightness),
                              textColor: AppStyle.inkFor(brightness),
                              title: state.isTimeExpired
                                  ? AppHelpers.getTranslation(TrKeys.resendOtp)
                                  : state.timerText,
                              onPressed: () {
                                if (state.isTimeExpired) {
                                  if (widget.isResetPassword) {
                                    notifier.resendResetConfirmation(
                                      context,
                                      widget.userModel.email ?? "",
                                    );
                                    return;
                                  } else {
                                    widget.verificationId.isEmpty
                                        ? notifier.resendConfirmation(
                                            context,
                                            widget.userModel.email ?? "",
                                            isDeferredOtp:
                                                widget.isDeferredOtp ||
                                                widget.isEmailSignUp,
                                          )
                                        : notifier.sendCodeToNumber(
                                            context,
                                            widget.userModel.email ?? "",
                                            useBackendOtp:
                                                widget.isDeferredOtp,
                                          );
                                  }
                                  notifier.startTimer();
                                  if (widget.isEmailSignUp) {
                                    setState(() => _note = AuthTrKeys.codeSentAgain);
                                    _waitForCode();
                                  }
                                }
                              },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: CustomButton(
                              isLoading: state.isLoading,
                              title: AppHelpers.getTranslation(
                                TrKeys.confirmation,
                              ),
                              onPressed: () {
                                if (state.confirmCode.length == 6) {
                                  if (widget.isResetPassword) {
                                    notifier.confirmCodeResetPasswordWithPhone(
                                      context,
                                      widget.userModel.email ?? "",
                                      widget.verificationId,
                                    );
                                  } else {
                                    widget.verificationId.isEmpty
                                        ? notifier.confirmCode(
                                            context,
                                            ref,
                                            isDeferredOtp:
                                                widget.isDeferredOtp,
                                            email:
                                                widget.userModel.email ?? '',
                                            onVerified: widget.isEmailSignUp
                                                ? (data) => ref
                                                      .read(
                                                        registerProvider
                                                            .notifier,
                                                      )
                                                      .finishEmailSignUp(
                                                        context,
                                                        data,
                                                      )
                                                : null,
                                          ) // Pass ref here
                                        : notifier.confirmCodeWithPhone(
                                            context: context,
                                            verificationId:
                                                widget.verificationId,
                                            ref: ref, // Pass ref here
                                            useBackendOtp:
                                                widget.isDeferredOtp,
                                            isDeferredOtp:
                                                widget.isDeferredOtp,
                                            onSuccess: widget.editPhone
                                                ? () {
                                                    if (widget.editPhone) {
                                                      ref
                                                          .read(
                                                            editProfileProvider
                                                                .notifier,
                                                          )
                                                          .editProfile(
                                                            context,
                                                            ProfileData(
                                                              phone: widget
                                                                  .userModel
                                                                  .email,
                                                              firstname: ref
                                                                      .watch(
                                                                        profileProvider,
                                                                      )
                                                                      .userData
                                                                      ?.firstname ??
                                                                  "",
                                                            ),
                                                          );
                                                      return;
                                                    }
                                                  }
                                                : null,
                                          );
                                  }
                                }
                              },
                              // AppStyle.cardDark stays a static read: the
                              // raised-card role has no brightness-taking
                              // helper on base_sdk's AppStyle yet, and adding
                              // one is core's call, not this package's. It
                              // resolves correctly all the same now that this
                              // element depends on the inherited theme — the
                              // flip rebuilds the build that reads it.
                              background: state.isConfirm
                                  ? AppStyle.inkFor(brightness)
                                  : AppStyle.cardFor(brightness),
                              textColor: state.isConfirm
                                  ? (brightness == Brightness.dark ? AppStyle.black : AppStyle.white)
                                  : AppStyle.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isEmailSignUp)
                        Padding(
                          padding: EdgeInsets.only(top: 8.h, bottom: MediaQuery.paddingOf(context).bottom),
                          child: TextButton(
                            key: RegisterConfirmationPage.otherEmailKey,
                            onPressed: _otherEmail,
                            child: Text(
                              AppHelpers.getTranslation(AuthTrKeys.resetOtherEmail),
                              style: AppStyle.interNormal(
                                size: 14,
                                color: AppStyle.inkFor(brightness),
                                textDecoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
