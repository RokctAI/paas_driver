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
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:remixicon/remixicon.dart';

import 'package:base_sdk/src/application/connectors/email_connector.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/custom_textformfield.dart';
import 'package:base_sdk/src/presentation/pages/profile/widgets/profile_nav_tile.dart';
import 'package:base_sdk/src/presentation/pages/profile/widgets/profile_section_card.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

String _t(String key) => AppHelpers.getTranslation(key);

/// The shared Connectors screen (Ray approved the render 2026-12-08): one
/// curated list that every module and Sticks share. Today it holds Email;
/// Calendar and the apps Sticks sign in to join as they move to the shared
/// connection. [embedded] = inside a plane host's detail (no back row).
class ConnectorsPage extends StatefulWidget {
  final EmailConnector connector;
  final bool embedded;
  const ConnectorsPage({super.key, this.connector = const EmailConnector(), this.embedded = false});

  @override
  State<ConnectorsPage> createState() => _ConnectorsPageState();
}

class _ConnectorsPageState extends State<ConnectorsPage> {
  late Future<EmailConnection> _email = _load();

  Future<EmailConnection> _load() =>
      widget.connector.status().catchError((_) => const EmailConnection());

  void _reload() {
    if (!mounted) return;
    setState(() {
      _email = _load();
    });
  }

  Future<void> _openEmail(EmailConnection now) async {
    if (now.connected) {
      await widget.connector.disconnect().catchError((_) => now);
      _reload();
      return;
    }
    final done = await showAppSheet<bool>(context, (_) => EmailConnectSheet(connector: widget.connector));
    if (done == true) _reload();
  }

  Widget _chip(BuildContext context, String text, {required bool on}) {
    final b = Theme.of(context).brightness;
    final dark = b == Brightness.dark;
    final bg = on ? (dark ? const Color(0xFF1D3B26) : const Color(0xFFE6F4EA)) : (dark ? const Color(0xFF2C2C2E) : const Color(0xFFEDEDED));
    final fg = on ? (dark ? const Color(0xFF7FD49A) : const Color(0xFF1E7B34)) : AppStyle.inkFor(b);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.r, vertical: 4.r),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20.r)),
      child: Text(text, style: AppStyle.interSemi(size: 12.sp, color: fg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return Scaffold(
      backgroundColor: AppStyle.surfaceFor(b),
      body: SafeArea(
        child: FutureBuilder<EmailConnection>(
          future: _email,
          builder: (context, snap) {
            final email = snap.data;
            final tile = email == null
                ? const SizedBox.shrink()
                : ProfileNavTile(
                    key: const ValueKey('base.connectors.email'),
                    icon: Remix.mail_line,
                    title: _t(TrKeys.email),
                    subtitle: email.connected ? email.email : _t(TrKeys.connectorAnyMailbox),
                    trailing: _chip(context,
                        email.connected ? _t(TrKeys.connectorConnected) : _t(TrKeys.connectorConnect),
                        on: email.connected),
                    onTap: () => _openEmail(email),
                  );
            return ListView(
              padding: EdgeInsets.fromLTRB(16.r, 12.r, 16.r, 24.r),
              children: [
                Row(children: [
                  if (!widget.embedded) ...[
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Icon(Remix.arrow_left_line, color: AppStyle.inkFor(b)),
                    ),
                    SizedBox(width: 12.r),
                  ],
                  Expanded(
                    child: Text(_t(TrKeys.connectors),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.interBold(size: 22.sp, color: AppStyle.inkFor(b))),
                  ),
                ]),
                SizedBox(height: 8.r),
                Text(_t(TrKeys.connectorsSub),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.interRegular(size: 14.sp, color: AppStyle.secondaryInkFor(b))),
                SizedBox(height: 20.r),
                if (email != null)
                  ProfileSectionCard(
                    title: email.connected ? _t(TrKeys.connectorConnected) : _t(TrKeys.connectorAvailable),
                    child: tile,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Email and password once; server fields only when they could not be found.
class EmailConnectSheet extends StatefulWidget {
  final EmailConnector connector;
  const EmailConnectSheet({super.key, this.connector = const EmailConnector()});

  @override
  State<EmailConnectSheet> createState() => _EmailConnectSheetState();
}

class _EmailConnectSheetState extends State<EmailConnectSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _imap = TextEditingController();
  final _smtp = TextEditingController();
  bool _servers = false;
  bool _busy = false;
  String? _note;

  @override
  void dispose() {
    for (final c in [_email, _password, _imap, _smtp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() {
      _busy = true;
      _note = null;
    });
    EmailConnection r;
    try {
      r = await widget.connector.connect(
        email: _email.text,
        password: _password.text,
        imapHost: _servers ? _imap.text : null,
        smtpHost: _servers ? _smtp.text : null,
      );
    } catch (_) {
      r = EmailConnection(message: _t(TrKeys.connectorCouldNotConnect));
    }
    if (!mounted) return;
    if (r.connected) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _servers = _servers || r.needsServers;
      _note = (r.message ?? '').isEmpty ? _t(TrKeys.connectorCouldNotConnect) : r.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    Widget gap() => SizedBox(height: 12.r);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.r, 4.r, 16.r, 16.r + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHead(icon: Remix.mail_line, title: _t(TrKeys.email), sub: _t(TrKeys.connectorAnyMailbox)),
          gap(),
          CustomTextFormField(
            key: const ValueKey('base.connectors.email.address'),
            controller: _email,
            hint: _t(TrKeys.connectorEmailAddress),
            inputType: TextInputType.emailAddress,
          ),
          gap(),
          CustomTextFormField(
            key: const ValueKey('base.connectors.email.password'),
            controller: _password,
            hint: _t(TrKeys.password),
            obscure: true,
          ),
          if (_servers) ...[
            gap(),
            CustomTextFormField(
                key: const ValueKey('base.connectors.email.imap'), controller: _imap, hint: _t(TrKeys.connectorIncomingServer)),
            gap(),
            CustomTextFormField(
                key: const ValueKey('base.connectors.email.smtp'), controller: _smtp, hint: _t(TrKeys.connectorOutgoingServer)),
          ],
          if (_note != null) ...[
            gap(),
            Text(_note!,
                key: const ValueKey('base.connectors.email.note'),
                style: AppStyle.interRegular(size: 13.sp, color: AppStyle.red)),
          ],
          gap(),
          Text(_t(TrKeys.connectorPasswordStaysHere),
              style: AppStyle.interRegular(size: 12.sp, color: AppStyle.secondaryInkFor(b))),
          gap(),
          CustomButton(
            key: const ValueKey('base.connectors.email.connect'),
            title: _t(TrKeys.connectorConnect),
            isLoading: _busy,
            onPressed: _busy ? null : _connect,
          ),
        ],
      ),
    );
  }
}
