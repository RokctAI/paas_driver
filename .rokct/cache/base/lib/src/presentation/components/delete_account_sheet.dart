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

/// One line of "what goes with it" on the Delete account sheet. [title] and
/// [subtitle] are TrKeys; the sheet translates them.
class DeleteAccountItem {
  final IconData icon;
  final String title;
  final String subtitle;
  const DeleteAccountItem(this.icon, this.title, this.subtitle);
}

/// The sign-in line every app shows first: the server deletes the user, or
/// turns it off when the business still holds records linked to it.
const DeleteAccountItem deleteAccountSignInItem = DeleteAccountItem(
  Remix.login_box_line,
  TrKeys.deleteGoneSignIn,
  TrKeys.deleteGoneSignInSub,
);

/// Opens the Delete account sheet: what goes with the account, a red button
/// that has to be held down, and a big Keep my account button. [onDelete]
/// does the deleting (and the leaving on success); the sheet only shows that
/// it is busy and comes back to life if the person is still on it after.
///
/// The shared look of the Sticks sheet (agent#755) for the base_sdk apps:
/// colours and fonts come from AppStyle, so each app keeps its own.
void showDeleteAccountSheet(
  BuildContext context, {
  required List<DeleteAccountItem> items,
  required Future<void> Function() onDelete,
}) {
  AppHelpers.showCustomModalBottomSheet(
    context: context,
    themedSurface: true,
    paddingTop: 80,
    modal: DeleteAccountSheet(items: items, onDelete: onDelete),
  );
}

class DeleteAccountSheet extends StatefulWidget {
  final List<DeleteAccountItem> items;
  final Future<void> Function() onDelete;

  const DeleteAccountSheet({
    super.key,
    required this.items,
    required this.onDelete,
  });

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  bool _busy = false;

  Future<void> _delete() async {
    setState(() => _busy = true);
    try {
      await widget.onDelete();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppHelpers.getTranslation;
    final b = Theme.of(context).brightness;
    final ink = AppStyle.inkFor(b);
    final soft = AppStyle.secondaryInkFor(b);
    Widget gone(DeleteAccountItem item, int i) => Padding(
      key: ValueKey('delete_account.item.$i'),
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppStyle.cardFor(b),
              shape: BoxShape.circle,
              border: Border.all(color: AppStyle.strokeFor(b)),
            ),
            child: Icon(item.icon, size: 18, color: ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(item.title),
                  style: AppStyle.interSemi(size: 14, color: ink),
                ),
                const SizedBox(height: 2),
                Text(
                  t(item.subtitle),
                  style: AppStyle.interRegular(size: 13, color: soft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          key: const ValueKey('delete_account.sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppStyle.strokeFor(b),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(
                  Remix.delete_bin_line,
                  size: 16,
                  color: AppStyle.red,
                ),
                const SizedBox(width: 6),
                Text(
                  t(TrKeys.deleteAccount).toUpperCase(),
                  style: AppStyle.interSemi(
                    size: 12,
                    color: AppStyle.red,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t(TrKeys.deleteYourAccount),
              style: AppStyle.interBold(size: 22, color: ink),
            ),
            const SizedBox(height: 6),
            Text(
              t(TrKeys.deleteAccountCannotBeUndone),
              style: AppStyle.interRegular(size: 14, color: soft),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < widget.items.length; i++)
              gone(widget.items[i], i),
            const SizedBox(height: 10),
            HoldToDeleteButton(
              key: const ValueKey('delete_account.hold'),
              label: t(
                _busy ? TrKeys.deletingYourAccount : TrKeys.holdToDeleteAccount,
              ),
              onHeld: _busy ? null : _delete,
            ),
            const SizedBox(height: 10),
            SizedBox(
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
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: Text(
                  t(TrKeys.keepMyAccount),
                  style: AppStyle.interSemi(size: 15, color: AppStyle.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A red outline button that fills while it is held and fires [onHeld] once
/// full. Letting go early empties it again; a tap alone never deletes. Null
/// [onHeld] greys it out.
class HoldToDeleteButton extends StatefulWidget {
  final String label;
  final VoidCallback? onHeld;
  final Duration hold;

  const HoldToDeleteButton({
    super.key,
    required this.label,
    this.onHeld,
    this.hold = const Duration(milliseconds: 1500),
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
            HapticFeedback.heavyImpact();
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
    final on = widget.onHeld != null;
    final soft = AppStyle.faintFor(b);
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
            final fg = !on
                ? soft
                : (_fill.value > .5 ? AppStyle.white : AppStyle.red);
            return Container(
              height: 50,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: on
                    ? AppStyle.red.withValues(
                        alpha: b == Brightness.dark ? .14 : .08,
                      )
                    : AppStyle.cardFor(b),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: on ? AppStyle.red : AppStyle.strokeFor(b),
                  width: 2,
                ),
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: _fill.value,
                    heightFactor: 1,
                    child: const ColoredBox(color: AppStyle.red),
                  ),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Remix.delete_bin_line, size: 18, color: fg),
                        const SizedBox(width: 8),
                        Text(
                          widget.label,
                          style: AppStyle.interSemi(size: 14.5, color: fg),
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
