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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:remixicon/remixicon.dart';
import 'package:sms_autofill/sms_autofill.dart';

import 'package:base_sdk/src/di/injection.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/navigation/app_routes.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:base_sdk/src/presentation/components/loading.dart';
import 'package:base_sdk/src/presentation/components/text_fields/outline_bordered_text_field.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:base_sdk/src/services/app_connectivity.dart';
import 'package:base_sdk/src/services/app_error_reporter.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/app_validators.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

import 'package:auth_sdk/src/common/domain/interface/email_password_reset.dart';
import 'package:auth_sdk/src/common/services/auth_tr_keys.dart';

enum _Step { email, code, done }

enum _Busy { send, again, save }

/// "Forgot password?" by email, for every app (queue item 455): type the
/// email, get a 6-digit code, type it with a new password, sign in. The same
/// steps, words and server calls as the website's page (Users
/// auth/nextjs forgot-password, queue item 446), in the login sheet's look.
/// It says the same whether or not the email has an account.
///
/// Why: an app that signs in with email opened a reset sheet without a box to
/// type the email in, and the Sticks app answered "not in the app yet".
class EmailResetSheet extends StatefulWidget {
  const EmailResetSheet({super.key, this.initialEmail, this.sendNow = false, this.onSignIn});

  /// What the person already typed at sign-in.
  final String? initialEmail;

  /// Asks for the code at once: the email was typed on the sheet before.
  final bool sendNow;

  /// Opens the sign-in this sheet was opened from, with the email filled in.
  /// Null where it was not (Change password in the profile): every sign-in
  /// has then ended, this device's too, so it goes to the login page.
  final void Function(BuildContext context, String email)? onSignIn;

  static const Key emailKey = ValueKey('auth.reset.email');
  static const Key sendKey = ValueKey('auth.reset.send');
  static const Key codeKey = ValueKey('auth.reset.code');
  static const Key passwordKey = ValueKey('auth.reset.password');
  static const Key saveKey = ValueKey('auth.reset.save');
  static const Key againKey = ValueKey('auth.reset.again');
  static const Key otherEmailKey = ValueKey('auth.reset.other_email');
  static const Key signInKey = ValueKey('auth.reset.sign_in');
  static const Key backKey = ValueKey('auth.reset.back');
  static const Key problemKey = ValueKey('auth.reset.problem');
  static const Key sentAgainKey = ValueKey('auth.reset.sent_again');

  /// Same as sign-up on the website asks for.
  static const int shortestPassword = 8;

  @override
  State<EmailResetSheet> createState() => _EmailResetSheetState();
}

class _EmailResetSheetState extends State<EmailResetSheet> {
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail?.trim() ?? '');
  final TextEditingController _password = TextEditingController();
  _Step _step = _Step.email;
  _Busy? _busy;
  String _code = '';
  bool _showPassword = false;

  /// The translation key of what went wrong, null when nothing did.
  String? _problem;

  /// Another code was asked for: only the newest one works.
  bool _sentAgain = false;

  @override
  void initState() {
    super.initState();
    if (widget.sendNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_send());
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _address => _email.text.trim();

  void _edited() {
    if (_problem != null) setState(() => _problem = null);
  }

  /// Runs one server step; true when it went through.
  Future<bool> _run(_Busy what, Future<ApiResult<Object?>> Function() ask) async {
    if (_busy != null) return false;
    setState(() {
      _busy = what;
      _problem = null;
      _sentAgain = false;
    });
    String? problem;
    if (!await AppConnectivity.connectivity()) {
      problem = TrKeys.checkYourNetworkConnection;
    } else {
      final result = await ask();
      problem = result.when(
        success: (_) => null,
        failure: (_, status) {
          if (status == 429) return AuthTrKeys.resetProblemWait;
          if (what == _Busy.save && status >= 400 && status < 500) return AuthTrKeys.resetProblemCode;
          // Only the step and the status: never the email, code or password.
          AppErrorReporter.reportCall('password reset ${what.name}', status: status);
          return AuthTrKeys.resetProblemLater;
        },
      );
    }
    if (!mounted) return false;
    setState(() {
      _busy = null;
      _problem = problem;
    });
    return problem == null;
  }

  Future<void> _send({bool again = false}) async {
    if (!AppValidators.isValidEmail(_address)) {
      setState(() => _problem = AuthTrKeys.resetProblemEmail);
      return;
    }
    final sent = await _run(
      again ? _Busy.again : _Busy.send,
      () => authRepository.forgotPassword(email: _address),
    );
    if (!sent) return;
    setState(() {
      _step = _Step.code;
      _code = '';
      _sentAgain = again;
    });
  }

  Future<void> _save() async {
    if (_code.length != 6) {
      setState(() => _problem = AuthTrKeys.resetProblemCode);
      return;
    }
    if (_password.text.length < EmailResetSheet.shortestPassword) {
      setState(() => _problem = AuthTrKeys.resetProblemShort);
      return;
    }
    final repo = authRepository;
    final saved = await _run(
      _Busy.save,
      () async => repo is EmailPasswordReset
          ? await (repo as EmailPasswordReset)
              .resetPasswordWithCode(email: _address, verifyCode: _code, password: _password.text)
          : const ApiResult<void>.failure(error: 'no password reset', statusCode: 501),
    );
    if (!saved) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = _Step.done;
      _code = '';
      _password.clear();
    });
  }

  void _otherEmail() => setState(() {
        _step = _Step.email;
        _code = '';
        _problem = null;
        _sentAgain = false;
      });

  Future<void> _signIn() async {
    final open = widget.onSignIn;
    if (open != null) {
      Navigator.of(context).pop();
      open(context, _address);
      return;
    }
    // This device's session ended on the server with the others; forget it here.
    if (LocalStorage.getToken().isNotEmpty) await userRepository.logoutAccount(fcm: '');
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    unawaited(AppRoutes.I.replaceLoginRoute(context));
  }

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final Color ink = AppStyle.inkFor(brightness);
    final Color onInk = brightness == Brightness.dark ? AppStyle.black : AppStyle.white;
    String t(String key) => AppHelpers.getTranslation(key);

    Widget button(Key key, String title, VoidCallback onPressed, {bool waits = false}) => CustomButton(
          key: key,
          isLoading: waits,
          title: t(title),
          background: ink,
          textColor: onInk,
          onPressed: onPressed,
        );
    Widget link(Key key, String title, VoidCallback onPressed) => TextButton(
          key: key,
          onPressed: onPressed,
          style: TextButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.r)),
          child: Text(
            t(title),
            style: AppStyle.interNormal(size: 12, color: ink, textDecoration: TextDecoration.underline),
          ),
        );

    final (String title, String sub) = switch (_step) {
      _Step.email => (AuthTrKeys.resetTitle, AuthTrKeys.resetSub),
      _Step.code => (AuthTrKeys.resetCodeTitle, AuthTrKeys.resetCodeSub),
      _Step.done => (AuthTrKeys.resetDoneTitle, AuthTrKeys.resetDoneSub),
    };
    final String? note = _problem ?? (_sentAgain ? AuthTrKeys.resetSentAgain : null);

    return Directionality(
      textDirection: LocalStorage.getLangLtr() ? TextDirection.ltr : TextDirection.rtl,
      child: AbsorbPointer(
        absorbing: _busy != null,
        child: KeyboardDismisser(
          child: Container(
            margin: MediaQuery.of(context).viewInsets,
            color: AppStyle.surfaceFor(brightness),
            width: double.infinity,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSheetHead(icon: Remix.lock_password_line, title: t(title), sub: t(sub)),
                  if (_step == _Step.email)
                    OutlinedBorderTextField(
                      key: EmailResetSheet.emailKey,
                      label: t(TrKeys.email).toUpperCase(),
                      textController: _email,
                      inputType: TextInputType.emailAddress,
                      textCapitalization: TextCapitalization.none,
                      onChanged: (_) => _edited(),
                    ),
                  if (_step == _Step.code) ...[
                    Text(
                      t(AuthTrKeys.resetCodeLabel).toUpperCase(),
                      style: AppStyle.interNormal(size: 9, color: ink),
                    ),
                    10.verticalSpace,
                    SizedBox(
                      height: 56,
                      child: PinFieldAutoFill(
                        key: EmailResetSheet.codeKey,
                        codeLength: 6,
                        currentCode: _code,
                        autoFocus: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onCodeChanged: (code) {
                          final typed = code ?? '';
                          if (typed == _code) return;
                          setState(() {
                            _code = typed;
                            _problem = null;
                          });
                        },
                        cursor: Cursor(width: 1, height: 24, color: ink, enabled: true),
                        decoration: BoxLooseDecoration(
                          gapSpace: 10.r,
                          radius: Radius.circular(8.r),
                          textStyle: AppStyle.interNormal(size: 18, color: ink),
                          bgColorBuilder: FixedColorBuilder(AppStyle.cardFor(brightness)),
                          strokeColorBuilder: FixedColorBuilder(
                            _problem == AuthTrKeys.resetProblemCode ? AppStyle.red : AppStyle.strokeFor(brightness),
                          ),
                        ),
                      ),
                    ),
                    28.verticalSpace,
                    OutlinedBorderTextField(
                      key: EmailResetSheet.passwordKey,
                      label: t(AuthTrKeys.resetNewPassword).toUpperCase(),
                      textController: _password,
                      textCapitalization: TextCapitalization.none,
                      obscure: _showPassword,
                      suffixIcon: IconButton(
                        splashRadius: 25,
                        icon: Icon(
                          _showPassword ? Remix.eye_line : Remix.eye_close_line,
                          color: AppStyle.secondaryInkFor(brightness),
                          size: 20.r,
                        ),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                      descriptionText: t(AuthTrKeys.resetNewPasswordHint),
                      onChanged: (_) => _edited(),
                    ),
                  ],
                  if (note != null) ...[
                    16.verticalSpace,
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        t(note),
                        key: _problem != null ? EmailResetSheet.problemKey : EmailResetSheet.sentAgainKey,
                        style: AppStyle.interRegular(size: 14, color: _problem != null ? AppStyle.red : ink),
                      ),
                    ),
                  ],
                  28.verticalSpace,
                  switch (_step) {
                    _Step.email => button(EmailResetSheet.sendKey, AuthTrKeys.resetSend, () => unawaited(_send()),
                        waits: _busy == _Busy.send),
                    _Step.code => button(EmailResetSheet.saveKey, AuthTrKeys.resetSave, () => unawaited(_save()),
                        waits: _busy == _Busy.save),
                    _Step.done => button(EmailResetSheet.signInKey, AuthTrKeys.twoFactorSignIn, () => unawaited(_signIn())),
                  },
                  8.verticalSpace,
                  if (_step == _Step.email && widget.onSignIn != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: link(EmailResetSheet.backKey, AuthTrKeys.resetBack, () => unawaited(_signIn())),
                    ),
                  if (_step == _Step.code)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_busy == _Busy.again)
                          const SizedBox(width: 120, height: 48, child: Loading())
                        else
                          link(EmailResetSheet.againKey, AuthTrKeys.resetSendAgain, () => unawaited(_send(again: true))),
                        link(EmailResetSheet.otherEmailKey, AuthTrKeys.resetOtherEmail, _otherEmail),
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
