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

// One look for every sheet and question in every app (Ray, 2026-11-29: no
// plain Material list sheets or AlertDialogs anywhere). Taken from the Delete
// account sheet: a small tag, a heading, a line of explanation, rows with a
// round icon, and full-width buttons at the foot. Colours and fonts come
// from [AppSheetLook]; an app with its own palette (Sticks) passes its own.

import 'package:flutter/material.dart';

import '../theme/app_style.dart';

/// The colours and fonts a sheet is drawn with. [AppSheetLook.of] gives the
/// one set on the theme, or one made from AppStyle.
@immutable
class AppSheetLook extends ThemeExtension<AppSheetLook> {
  final Color paper, card, rule, ink, ink2, soft, alert, onInk;
  final TextStyle Function(double size, Color color) head, label, body;

  const AppSheetLook({
    required this.paper,
    required this.card,
    required this.rule,
    required this.ink,
    required this.ink2,
    required this.soft,
    required this.alert,
    required this.onInk,
    required this.head,
    required this.label,
    required this.body,
  });

  factory AppSheetLook.fromAppStyle(Brightness b) => AppSheetLook(
        paper: AppStyle.surfaceFor(b),
        card: AppStyle.cardFor(b),
        rule: AppStyle.strokeFor(b),
        ink: AppStyle.inkFor(b),
        ink2: AppStyle.inkFor(b),
        soft: AppStyle.secondaryInkFor(b),
        alert: AppStyle.red,
        onInk: b == Brightness.dark ? AppStyle.black : AppStyle.white,
        head: (s, c) => AppStyle.interBold(size: s, color: c),
        label: (s, c) => AppStyle.interSemi(size: s, color: c),
        body: (s, c) => AppStyle.interRegular(size: s, color: c),
      );

  static AppSheetLook of(BuildContext context) {
    final t = Theme.of(context);
    return t.extension<AppSheetLook>() ?? AppSheetLook.fromAppStyle(t.brightness);
  }

  @override
  AppSheetLook copyWith() => this;

  @override
  AppSheetLook lerp(AppSheetLook? other, double t) => t < .5 || other == null ? this : other;
}

/// Opens a sheet: the look's paper, a drag handle, phone width on a tablet.
/// [look] overrides the theme's; [wrap] puts the app's own scopes around the
/// content (the sheet's route sits above them). With [scroll] the content
/// gets the standard padding and scrolls; without it the content does both.
/// A sheet that must be answered passes `dismissible: false`.
Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool scroll = true,
  AppSheetLook? look,
  Widget Function(Widget child)? wrap,
  bool dismissible = true,
}) {
  // The paper and the look are read inside the builder, not once at open, so
  // a theme-mode flip restyles a sheet that is already showing.
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (ctx) {
      final AppSheetLook l = look ?? AppSheetLook.of(ctx);
      final ThemeData theme = Theme.of(ctx);
      Widget child = Builder(builder: builder);
      if (scroll) {
        child = Padding(
          padding: EdgeInsets.fromLTRB(20, dismissible ? 0 : 24, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(child: child),
        );
      }
      child = Theme(
        data: theme.copyWith(extensions: [...theme.extensions.values.where((e) => e is! AppSheetLook), l]),
        child: child,
      );
      // The handle is part of the paper: drawn by the route it would sit on the
      // transparent route background above the sheet.
      if (dismissible) {
        child = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [_SheetHandle(color: l.soft.withValues(alpha: .4)), Flexible(child: child)]);
      }
      child = Material(
        color: l.paper,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
      return wrap == null ? child : wrap(child);
    },
  );
}

/// The drag handle at the top of a dismissible sheet, inside its paper.
class _SheetHandle extends StatelessWidget {
  final Color color;
  const _SheetHandle({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Center(
        child: Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
      ),
    );
  }
}

/// A small outlined pill with an icon: what kind of sheet this is.
class AppSheetTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  const AppSheetTag(this.icon, this.label, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    final c = color ?? l.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: l.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c, width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: c),
        const SizedBox(width: 5),
        Text(label.toUpperCase(), style: l.label(10.5, c).copyWith(letterSpacing: 1.1)),
      ]),
    );
  }
}

/// The top of a sheet: a tag, a heading, and one line.
class AppSheetHead extends StatelessWidget {
  final IconData icon;

  /// The pill above the heading; null leaves it out.
  final String? tag;
  final String title;
  final String? sub;
  final Color? color;
  const AppSheetHead({super.key, required this.icon, this.tag, required this.title, this.sub, this.color});

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (tag != null) ...[
        Align(alignment: Alignment.centerLeft, child: AppSheetTag(icon, tag!, color: color)),
        const SizedBox(height: 8),
      ],
      Text(title, style: l.head(22, l.ink)),
      if (sub != null) ...[
        const SizedBox(height: 6),
        Text(sub!, style: l.body(14, l.ink2).copyWith(height: 1.4)),
      ],
      const SizedBox(height: 16),
    ]);
  }
}

/// One choice: a round icon, a label and an optional second line.
class AppSheetOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final bool danger;

  /// Drawn in the round slot in place of [icon], e.g. a map app's logo.
  final Widget? leading;
  const AppSheetOption({super.key, required this.icon, required this.title, this.sub, this.onTap, this.danger = false, this.leading});

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    final c = danger ? l.alert : l.ink2;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: l.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: l.rule)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: l.paper, shape: BoxShape.circle, border: Border.all(color: l.rule)),
                child: leading != null ? ClipOval(child: SizedBox.expand(child: leading)) : Icon(icon, size: 17, color: c),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: l.label(14, danger ? l.alert : l.ink)),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(sub!, style: l.body(13, l.soft).copyWith(height: 1.35)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

enum AppSheetButtonKind { filled, outline, danger }

/// A full-width sheet button. Null [onTap] greys it out.
class AppSheetButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final AppSheetButtonKind kind;
  final IconData? icon;
  const AppSheetButton(this.label, {super.key, this.onTap, this.kind = AppSheetButtonKind.filled, this.icon});

  @override
  Widget build(BuildContext context) {
    final l = AppSheetLook.of(context);
    final off = onTap == null;
    final (fg, bg, edge) = off
        ? (l.soft, kind == AppSheetButtonKind.outline ? l.card : l.rule, l.rule)
        : switch (kind) {
            AppSheetButtonKind.filled => (l.onInk, l.ink, l.ink),
            AppSheetButtonKind.outline => (l.ink, l.card, l.ink),
            AppSheetButtonKind.danger => (Colors.white, l.alert, l.alert),
          };
    return Semantics(
      button: true,
      enabled: !off,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: edge, width: 2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: l.label(14.5, fg))),
          ]),
        ),
      ),
    );
  }
}

/// A choice for [askAppMenu].
class AppSheetChoice<T> {
  final T value;
  final IconData icon;
  final String title;
  final String? sub;
  final bool danger;
  final Key? key;

  /// Drawn in the round slot in place of [icon]; see [AppSheetOption.leading].
  final Widget? leading;
  const AppSheetChoice(this.value, this.icon, this.title, {this.sub, this.danger = false, this.key, this.leading});
}

/// A list of choices in a sheet; resolves to the picked value or null.
Future<T?> askAppMenu<T>(
  BuildContext context,
  List<AppSheetChoice<T>> choices, {
  AppSheetHead? head,
  Widget? top,
  AppSheetLook? look,
  Widget Function(Widget child)? wrap,
}) =>
    showAppSheet<T>(
      context,
      look: look,
      wrap: wrap,
      (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (head != null) head,
        if (top != null) top,
        for (final c in choices)
          AppSheetOption(key: c.key, icon: c.icon, title: c.title, sub: c.sub, danger: c.danger, leading: c.leading, onTap: () => Navigator.pop(ctx, c.value)),
      ]),
    );

/// A yes/no question in a sheet; resolves true only on [yes].
Future<bool> askAppConfirm(
  BuildContext context, {
  required IconData icon,
  required String tag,
  required String title,
  String? sub,
  required String yes,
  required String no,
  bool danger = false,
  Key? yesKey,
  AppSheetLook? look,
  Widget Function(Widget child)? wrap,
}) async {
  final r = await showAppSheet<bool>(
    context,
    look: look,
    wrap: wrap,
    (ctx) {
      final l = AppSheetLook.of(ctx);
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AppSheetHead(icon: icon, tag: tag, title: title, sub: sub, color: danger ? l.alert : null),
        const SizedBox(height: 2),
        AppSheetButton(yes, key: yesKey, kind: danger ? AppSheetButtonKind.danger : AppSheetButtonKind.filled, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        AppSheetButton(no, kind: AppSheetButtonKind.outline, onTap: () => Navigator.pop(ctx, false)),
      ]);
    },
  );
  return r == true;
}
