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
import 'package:remixicon/remixicon.dart';

import '../../services/app_helpers.dart';
import '../../services/tr_keys.dart';
import '../theme/app_style.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';

/// One line of "what goes with it" on the Delete account sheet. [title] and
/// [subtitle] are TrKeys; the sheet translates them and fills `{0}`, `{1}`…
/// in the subtitle from [subtitleArgs].
class DeleteAccountItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Object?> subtitleArgs;
  final Key? key;
  const DeleteAccountItem(
    this.icon,
    this.title,
    this.subtitle, {
    this.subtitleArgs = const [],
    this.key,
  });
}

/// The sign-in line every app shows first: the server deletes the user, or
/// turns it off when the business still holds records linked to it.
const DeleteAccountItem deleteAccountSignInItem = DeleteAccountItem(
  Remix.login_box_line,
  TrKeys.deleteGoneSignIn,
  TrKeys.deleteGoneSignInSub,
);

/// For an app whose server asks for the account's password to delete it
/// (Sticks): the sheet shows a password box, and the hold button stays off
/// until it has text.
class DeleteAccountPassword {
  /// Deletes with the typed password; throws when the server says no, and
  /// the sheet then says so under the box. Once it returns the sheet closes
  /// and [showDeleteAccountSheet] resolves true.
  final Future<void> Function(String password) onDelete;
  const DeleteAccountPassword(this.onDelete);
}

/// Opens the Delete account sheet: what goes with the account, a red button
/// that has to be held down, and a big Keep my account button.
///
/// Give [onDelete] or [password], not both. [onDelete] does the deleting
/// (and the leaving on success); the sheet only shows that it is busy and
/// comes back to life if the person is still on it after. With [password]
/// the sheet asks for it first, closes itself once the account is gone and
/// resolves true; the caller then leaves.
///
/// The shared look of the Sticks sheet (agent#755) for the base_sdk apps:
/// colours and fonts come from AppStyle, so each app keeps its own. An app
/// with its own palette passes [look] (and [wrap] for its scopes, as
/// [showAppSheet] takes them); the sheet is then drawn as every shared
/// sheet is, in that look. [translate] reads the TrKeys (default
/// [AppHelpers.getTranslation]); [buzz] is the haptic when the hold button
/// fills (default a heavy impact).
Future<bool> showDeleteAccountSheet(
  BuildContext context, {
  required List<DeleteAccountItem> items,
  Future<void> Function()? onDelete,
  DeleteAccountPassword? password,
  AppSheetLook? look,
  Widget Function(Widget child)? wrap,
  String Function(String key)? translate,
  VoidCallback? buzz,
}) async {
  assert((onDelete == null) != (password == null), 'give onDelete or password');
  final done = await showAppSheet<bool>(
    context,
    (_) => DeleteAccountSheet(
      items: items,
      onDelete: onDelete,
      password: password,
      look: look,
      translate: translate,
      buzz: buzz,
    ),
    scroll: false,
    look: look,
    wrap: wrap,
  );
  return done == true;
}

class DeleteAccountSheet extends StatefulWidget {
  final List<DeleteAccountItem> items;
  final Future<void> Function()? onDelete;
  final DeleteAccountPassword? password;

  /// Draws the sheet as every shared sheet is (the tag pill, an outline
  /// Keep my account) in this look; null keeps the app's AppStyle look.
  final AppSheetLook? look;
  final String Function(String key)? translate;
  final VoidCallback? buzz;

  const DeleteAccountSheet({
    super.key,
    required this.items,
    this.onDelete,
    this.password,
    this.look,
    this.translate,
    this.buzz,
  }) : assert((onDelete == null) != (password == null));

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final _typed = TextEditingController();
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final password = widget.password;
    setState(() {
      _busy = true;
      _failed = false;
    });
    if (password == null) {
      try {
        await widget.onDelete!();
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    try {
      await password.onDelete(_typed.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translate ?? AppHelpers.getTranslation;
    final b = Theme.of(context).brightness;
    final l = widget.look;
    final shared = l != null;
    final ink = l?.ink ?? AppStyle.inkFor(b);
    final soft = l?.soft ?? AppStyle.secondaryInkFor(b);
    final card = l?.card ?? AppStyle.cardFor(b);
    final stroke = l?.rule ?? AppStyle.strokeFor(b);
    final alert = l?.alert ?? AppStyle.red;
    TextStyle head(double s, Color c) =>
        l?.head(s, c) ?? AppStyle.interBold(size: s, color: c);
    TextStyle label(double s, Color c) =>
        l?.label(s, c) ?? AppStyle.interSemi(size: s, color: c);
    TextStyle body(double s, Color c) =>
        l?.body(s, c) ?? AppStyle.interRegular(size: s, color: c);
    String sub(DeleteAccountItem item) {
      var s = t(item.subtitle);
      for (var i = 0; i < item.subtitleArgs.length; i++) {
        s = s.replaceAll('{$i}', '${item.subtitleArgs[i] ?? ''}');
      }
      return s;
    }

    final circle = shared ? 34.0 : 36.0;
    Widget gone(DeleteAccountItem item, int i) => Padding(
      key: item.key ?? ValueKey('delete_account.item.$i'),
      padding: EdgeInsets.only(bottom: shared ? 12 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: circle,
            height: circle,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: card,
              shape: BoxShape.circle,
              border: Border.all(color: stroke),
            ),
            child: Icon(item.icon, size: circle / 2, color: l?.ink2 ?? ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(item.title), style: label(14, ink)),
                const SizedBox(height: 2),
                Text(
                  sub(item),
                  style: shared
                      ? body(13, soft).copyWith(height: 1.35)
                      : body(13, soft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final password = widget.password;
    final tag = shared
        ? Align(
            alignment: Alignment.centerLeft,
            child: AppSheetTag(
              Remix.delete_bin_line,
              t(TrKeys.deleteAccount),
              color: alert,
            ),
          )
        : Row(
            children: [
              Icon(Remix.delete_bin_line, size: 16, color: alert),
              const SizedBox(width: 6),
              Text(
                t(TrKeys.deleteAccount).toUpperCase(),
                style: label(12, alert).copyWith(letterSpacing: 0.8),
              ),
            ],
          );
    final keep = shared
        ? AppSheetButton(
            t(TrKeys.keepMyAccount),
            key: const ValueKey('delete_account.keep'),
            kind: AppSheetButtonKind.outline,
            onTap: _busy ? null : () => Navigator.of(context).pop(false),
          )
        : SizedBox(
            height: 50,
            child: FilledButton(
              key: const ValueKey('delete_account.keep'),
              style: FilledButton.styleFrom(
                backgroundColor: AppStyle.primary,
                foregroundColor: AppStyle.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: Text(
                t(TrKeys.keepMyAccount),
                style: AppStyle.interSemi(size: 15, color: AppStyle.white),
              ),
            ),
          );
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, shared ? 0 : 12, 20, 20 + bottom),
      child: Column(
        key: const ValueKey('delete_account.sheet'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!shared) const SizedBox(height: 6),
          tag,
          const SizedBox(height: 8),
          Text(t(TrKeys.deleteYourAccount), style: head(22, ink)),
          const SizedBox(height: 6),
          Text(
            t(TrKeys.deleteAccountCannotBeUndone),
            style: shared
                ? body(14, l.ink2).copyWith(height: 1.4)
                : body(14, soft),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < widget.items.length; i++)
            gone(widget.items[i], i),
          if (password != null) ...[
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey('delete_account.password'),
              controller: _typed,
              enabled: !_busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: t(TrKeys.deleteAccountPasswordToConfirm),
              ),
            ),
            if (_failed) ...[
              const SizedBox(height: 8),
              Text(
                t(TrKeys.couldNotDeleteAccountCheckPassword),
                key: const ValueKey('delete_account.problem'),
                style: body(13, alert),
              ),
            ],
            const SizedBox(height: 18),
          ] else
            const SizedBox(height: 10),
          HoldToDeleteButton(
            key: const ValueKey('delete_account.hold'),
            label: t(
              _busy ? TrKeys.deletingYourAccount : TrKeys.holdToDeleteAccount,
            ),
            onHeld: _busy || (password != null && _typed.text.isEmpty)
                ? null
                : _delete,
            look: l,
            buzz: widget.buzz,
          ),
          const SizedBox(height: 10),
          keep,
        ],
      ),
    );
    return shared ? content : SafeArea(top: false, child: content);
  }
}

/// A red outline button that fills while it is held and fires [onHeld] once
/// full. Letting go early empties it again; a tap alone never deletes. Null
/// [onHeld] greys it out. [look] draws it in an app's own palette; [buzz]
/// replaces the heavy impact when it fills.
class HoldToDeleteButton extends StatefulWidget {
  final String label;
  final VoidCallback? onHeld;
  final Duration hold;
  final AppSheetLook? look;
  final VoidCallback? buzz;

  const HoldToDeleteButton({
    super.key,
    required this.label,
    this.onHeld,
    this.hold = const Duration(milliseconds: 1500),
    this.look,
    this.buzz,
  });

  @override
  State<HoldToDeleteButton> createState() => _HoldToDeleteButtonState();
}

class _HoldToDeleteButtonState extends State<HoldToDeleteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill =
      AnimationController(vsync: this, duration: widget.hold)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            (widget.buzz ?? HapticFeedback.heavyImpact)();
            widget.onHeld?.call();
            _fill.value = 0;
          }
        });

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  void _let() {
    if (_fill.isAnimating) _fill.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final l = widget.look;
    final on = widget.onHeld != null;
    final soft = l?.soft ?? AppStyle.faintFor(b);
    final red = l?.alert ?? AppStyle.red;
    final white = l == null ? AppStyle.white : Colors.white;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      onLongPress: on ? widget.onHeld : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _fill.forward() : null,
        onTapUp: on ? (_) => _let() : null,
        onTapCancel: on ? _let : null,
        child: AnimatedBuilder(
          animation: _fill,
          builder: (context, _) {
            final fg = !on ? soft : (_fill.value > .5 ? white : red);
            return Container(
              height: 50,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: on
                    ? red.withValues(alpha: b == Brightness.dark ? .14 : .08)
                    : (l?.card ?? AppStyle.cardFor(b)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: on ? red : (l?.rule ?? AppStyle.strokeFor(b)),
                  width: 2,
                ),
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: _fill.value,
                    heightFactor: 1,
                    child: ColoredBox(color: red),
                  ),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Remix.delete_bin_line, size: 18, color: fg),
                        const SizedBox(width: 8),
                        Text(
                          widget.label,
                          style:
                              l?.label(14.5, fg) ??
                              AppStyle.interSemi(size: 14.5, color: fg),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
