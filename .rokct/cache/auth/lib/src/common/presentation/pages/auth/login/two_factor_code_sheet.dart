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

// The two-factor code at sign-in, for every app (queue item 155; moved here
// from the Sticks app, which had the only one). After the password the
// backend may answer with a challenge instead of a token, for a user whose
// role needs a code; this sheet asks for the six-digit code from the
// person's authenticator app. On the first sign-in the challenge also
// carries the authenticator's set-up link, which opens the authenticator
// app (or is copied, to add by hand) before the code is typed.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';
import 'package:sms_autofill/sms_autofill.dart';
import 'package:url_launcher/url_launcher.dart' as launcher;

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/app_helpers.dart';

import 'package:auth_sdk/src/common/services/auth_tr_keys.dart';

/// Asks for the two-factor code; null when the person closes the sheet.
/// [setupUri] is the otpauth:// link sent on the first sign-in; [error] is
/// the line shown when the last code was refused. An app with its own
/// palette passes its [look] (and [wrap] for its own scopes), as with any
/// app sheet.
Future<String?> askTwoFactorCode(
  BuildContext context, {
  String? setupUri,
  String? error,
  AppSheetLook? look,
  Widget Function(Widget child)? wrap,
}) =>
    showAppSheet<String>(
      context,
      (_) => TwoFactorCodeSheet(setupUri: setupUri, error: error),
      scroll: false,
      look: look,
      wrap: wrap,
    );

/// The line for a code that was wrong. While the authenticator is still being
/// set up ([setupUri] is there), only the entry added now counts, so the line
/// says so.
///
/// Why fixed (fixed by Claude Duet, 2026-12-28; Ray: "Pin not working keep
/// saying try the newest one"): somebody whose authenticator was reset still
/// had the old entry, and "Try the newest one" sent them back to it.
String twoFactorWrongCodeText({String? setupUri}) => AppHelpers.getTranslation(
    (setupUri ?? '').trim().isEmpty ? AuthTrKeys.twoFactorWrongCode : AuthTrKeys.twoFactorWrongFirstCode);

class TwoFactorCodeSheet extends StatefulWidget {
  final String? setupUri;
  final String? error;
  const TwoFactorCodeSheet({super.key, this.setupUri, this.error});

  static const Key sheetKey = ValueKey('auth.two_factor.sheet');
  static const Key setupKey = ValueKey('auth.two_factor.setup');
  static const Key copiedKey = ValueKey('auth.two_factor.copied');
  static const Key codeKey = ValueKey('auth.two_factor.code');
  static const Key errorKey = ValueKey('auth.two_factor.error');
  static const Key sendKey = ValueKey('auth.two_factor.send');

  @override
  State<TwoFactorCodeSheet> createState() => _TwoFactorCodeSheetState();
}

class _TwoFactorCodeSheetState extends State<TwoFactorCodeSheet> {
  String _code = '';
  bool _copied = false;
  bool _sent = false;

  String get _digits => _code.replaceAll(RegExp(r'\D'), '');

  void _send() {
    if (_digits.length != 6 || _sent) return;
    _sent = true;
    Navigator.of(context).pop(_digits);
  }

  Future<void> _openAuthenticator(String link) async {
    final Uri? u = Uri.tryParse(link);
    bool opened = false;
    if (u != null && u.scheme == 'otpauth') {
      try {
        opened = await launcher.launchUrl(u, mode: launcher.LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (opened) return;
    // No authenticator app takes the link on this device: copy it, to add by hand.
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final AppSheetLook l = AppSheetLook.of(context);
    final String setup = (widget.setupUri ?? '').trim();
    final String error = (widget.error ?? '').trim();
    final double bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          key: TwoFactorCodeSheet.sheetKey,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetHead(
              icon: Remix.shield_keyhole_line,
              tag: AppHelpers.getTranslation(AuthTrKeys.twoFactorTag),
              title: AppHelpers.getTranslation(AuthTrKeys.twoFactorTitle),
              sub: AppHelpers.getTranslation(
                setup.isEmpty ? AuthTrKeys.twoFactorSub : AuthTrKeys.twoFactorFirstSub,
              ),
            ),
            if (setup.isNotEmpty) ...[
              AppSheetButton(
                AppHelpers.getTranslation(AuthTrKeys.twoFactorAddApp),
                key: TwoFactorCodeSheet.setupKey,
                icon: Remix.add_circle_line,
                kind: AppSheetButtonKind.outline,
                onTap: () => unawaited(_openAuthenticator(setup)),
              ),
              if (_copied) ...[
                const SizedBox(height: 6),
                Text(
                  AppHelpers.getTranslation(AuthTrKeys.twoFactorCopied),
                  key: TwoFactorCodeSheet.copiedKey,
                  style: l.body(13, l.soft),
                ),
              ],
              const SizedBox(height: 16),
            ],
            SizedBox(
              height: 56,
              child: PinFieldAutoFill(
                key: TwoFactorCodeSheet.codeKey,
                codeLength: 6,
                currentCode: _code,
                autoFocus: true,
                keyboardType: TextInputType.number,
                onCodeChanged: (String? c) {
                  setState(() => _code = c ?? '');
                  if (_digits.length == 6) _send();
                },
                cursor: Cursor(width: 1, height: 24, color: l.ink, enabled: true),
                decoration: BoxLooseDecoration(
                  gapSpace: 10,
                  radius: const Radius.circular(14),
                  strokeWidth: 1.5,
                  textStyle: l.head(22, l.ink),
                  bgColorBuilder: FixedColorBuilder(l.card),
                  strokeColorBuilder: FixedColorBuilder(error.isEmpty ? l.rule : l.alert),
                ),
              ),
            ),
            if (error.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(error, key: TwoFactorCodeSheet.errorKey, style: l.body(13, l.alert)),
            ],
            const SizedBox(height: 18),
            AppSheetButton(
              AppHelpers.getTranslation(AuthTrKeys.twoFactorSignIn),
              key: TwoFactorCodeSheet.sendKey,
              onTap: _digits.length == 6 ? _send : null,
            ),
          ],
        ),
      ),
    );
  }
}
